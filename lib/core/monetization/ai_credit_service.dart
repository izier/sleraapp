import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/entities/app_user.dart';
import '../config/cloud_functions_config.dart';
import '../network/dio_client.dart';
import '../services/guest_device_identity.dart';
import '../utils/logger.dart';
import 'ai_credit_policy.dart';

final aiCreditServiceProvider = Provider<AiCreditService>((ref) {
  return AiCreditService(
    dio: DioClient.createDio(),
    auth: FirebaseAuth.instance,
    appCheck: FirebaseAppCheck.instance,
  );
});

enum AiCreditDenialReason {
  insufficientCredits,
  dailyGuardrail,
  guestAiLimitReached,
  guestAiDisabled,
  unauthenticated,
  unavailable,
  invalidAction,
  unknown;

  static AiCreditDenialReason fromCode(String? value) {
    return switch (value) {
      'insufficient_credits' => AiCreditDenialReason.insufficientCredits,
      'daily_guardrail' => AiCreditDenialReason.dailyGuardrail,
      'GUEST_AI_LIMIT_REACHED' => AiCreditDenialReason.guestAiLimitReached,
      'GUEST_AI_DISABLED' => AiCreditDenialReason.guestAiDisabled,
      'unauthenticated' => AiCreditDenialReason.unauthenticated,
      'unavailable' => AiCreditDenialReason.unavailable,
      'invalid_action' => AiCreditDenialReason.invalidAction,
      _ => AiCreditDenialReason.unknown,
    };
  }

  String get code {
    return switch (this) {
      AiCreditDenialReason.insufficientCredits => 'insufficient_credits',
      AiCreditDenialReason.dailyGuardrail => 'daily_guardrail',
      AiCreditDenialReason.guestAiLimitReached => 'GUEST_AI_LIMIT_REACHED',
      AiCreditDenialReason.guestAiDisabled => 'GUEST_AI_DISABLED',
      AiCreditDenialReason.unauthenticated => 'unauthenticated',
      AiCreditDenialReason.unavailable => 'unavailable',
      AiCreditDenialReason.invalidAction => 'invalid_action',
      AiCreditDenialReason.unknown => 'unknown',
    };
  }
}

class AiCreditSpend {
  const AiCreditSpend({
    required this.accountId,
    required this.periodId,
    required this.ledgerId,
    required this.action,
    required this.cost,
  });

  factory AiCreditSpend.fromMap(
    Map<String, dynamic> data,
    AiCreditAction fallbackAction,
  ) {
    return AiCreditSpend(
      accountId: data['accountId']?.toString() ?? '',
      periodId: data['periodId']?.toString() ?? '',
      ledgerId: data['ledgerId']?.toString() ?? '',
      action:
          AiCreditAction.fromId(data['action']?.toString()) ?? fallbackAction,
      cost: data['cost'] is num ? (data['cost'] as num).toInt() : 0,
    );
  }

  final String accountId;
  final String periodId;
  final String ledgerId;
  final AiCreditAction action;
  final int cost;

  bool get canRefund =>
      accountId.isNotEmpty && periodId.isNotEmpty && ledgerId.isNotEmpty;
}

class AiCreditSpendResult {
  const AiCreditSpendResult._({
    required this.allowed,
    required this.reason,
    required this.action,
    required this.cost,
    this.spend,
    this.remainingMonthly,
    this.remainingDaily,
  });

  factory AiCreditSpendResult.allowed({
    required AiCreditAction action,
    required int cost,
    required AiCreditSpend spend,
    int? remainingMonthly,
    int? remainingDaily,
  }) {
    return AiCreditSpendResult._(
      allowed: true,
      reason: null,
      action: action,
      cost: cost,
      spend: spend,
      remainingMonthly: remainingMonthly,
      remainingDaily: remainingDaily,
    );
  }

  factory AiCreditSpendResult.denied({
    required AiCreditAction action,
    required AiCreditDenialReason reason,
    int? cost,
    int? remainingMonthly,
    int? remainingDaily,
  }) {
    return AiCreditSpendResult._(
      allowed: false,
      reason: reason,
      action: action,
      cost: cost ?? AiCreditPolicy.costFor(action),
      remainingMonthly: remainingMonthly,
      remainingDaily: remainingDaily,
    );
  }

  final bool allowed;
  final AiCreditDenialReason? reason;
  final AiCreditAction action;
  final int cost;
  final AiCreditSpend? spend;
  final int? remainingMonthly;
  final int? remainingDaily;
}

class AiCreditException implements Exception {
  const AiCreditException(this.reason);

  final AiCreditDenialReason reason;

  @override
  String toString() => reason.code;
}

class AiCreditService {
  AiCreditService({
    required Dio dio,
    required FirebaseAuth auth,
    required FirebaseAppCheck appCheck,
  }) : _dio = dio,
       _auth = auth,
       _appCheck = appCheck;

  final Dio _dio;
  final FirebaseAuth _auth;
  final FirebaseAppCheck _appCheck;

  Future<AiCreditSpendResult> spend({
    required AppUser user,
    required AiCreditAction action,
    String? sourceId,
  }) async {
    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      return AiCreditSpendResult.denied(
        action: action,
        reason: AiCreditDenialReason.unauthenticated,
      );
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('spendaicredit'),
        data: {
          'action': action.id,
          'sourceId': sourceId,
          'tier': user.effectiveSubscriptionTier().id,
          'householdId': user.currentHouseholdId,
        },
        options: Options(
          headers: await _headers(idToken),
          validateStatus: (status) => status != null && status < 600,
        ),
      );

      final data = response.data ?? const <String, dynamic>{};
      final cost = data['cost'] is num
          ? (data['cost'] as num).toInt()
          : AiCreditPolicy.costFor(action);
      final remainingMonthly = data['remainingMonthly'] is num
          ? (data['remainingMonthly'] as num).toInt()
          : null;
      final remainingDaily = data['remainingDaily'] is num
          ? (data['remainingDaily'] as num).toInt()
          : null;

      if (data['allowed'] == true) {
        return AiCreditSpendResult.allowed(
          action: action,
          cost: cost,
          spend: AiCreditSpend.fromMap(data, action),
          remainingMonthly: remainingMonthly,
          remainingDaily: remainingDaily,
        );
      }

      return AiCreditSpendResult.denied(
        action: action,
        reason: AiCreditDenialReason.fromCode(
          (data['code'] ?? data['reason'])?.toString(),
        ),
        cost: cost,
        remainingMonthly: remainingMonthly,
        remainingDaily: remainingDaily,
      );
    } catch (e, st) {
      const allowDebugBypass = bool.fromEnvironment(
        'SLERA_DEBUG_BYPASS_AI_CREDITS',
      );
      final isTransientNetworkError =
          e is DioException &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout);
      if (kDebugMode && (allowDebugBypass || isTransientNetworkError)) {
        Logger.warn('AiCreditService.spend using debug fallback: $e');
        return AiCreditSpendResult.allowed(
          action: action,
          cost: AiCreditPolicy.costFor(action),
          spend: AiCreditSpend(
            action: action,
            cost: AiCreditPolicy.costFor(action),
            accountId: 'debug_${user.id}',
            periodId: 'debug_period',
            ledgerId: 'debug_ledger',
          ),
          remainingMonthly: 999,
          remainingDaily: 999,
        );
      }
      Logger.error('AiCreditService.spend failed', e, st);
      return AiCreditSpendResult.denied(
        action: action,
        reason: AiCreditDenialReason.unavailable,
      );
    }
  }

  Future<void> refund(AiCreditSpend? spend) async {
    if (spend == null || !spend.canRefund) return;
    if (spend.accountId.startsWith('debug_')) return;

    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) return;

    try {
      await _dio.post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('refundaicredit'),
        data: {
          'accountId': spend.accountId,
          'periodId': spend.periodId,
          'ledgerId': spend.ledgerId,
        },
        options: Options(headers: await _headers(idToken)),
      );
    } catch (e, st) {
      Logger.error('AiCreditService.refund failed', e, st);
    }
  }

  Future<Map<String, String>> _headers(String idToken) async {
    final appCheckToken = await _appCheck.getToken();
    final deviceHeaders = await GuestDeviceIdentity.headers();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
      ...deviceHeaders,
      if (appCheckToken != null && appCheckToken.isNotEmpty)
        'X-Firebase-AppCheck': appCheckToken,
    };
  }
}
