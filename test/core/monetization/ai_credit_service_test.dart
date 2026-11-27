import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/core/monetization/ai_credit_service.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';

class FakeUser extends Fake implements User {
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'fake_id_token';
}

class FakeFirebaseAuth extends Fake implements FirebaseAuth {
  User? mockUser;

  @override
  User? get currentUser => mockUser;
}

class FakeFirebaseAppCheck extends Fake implements FirebaseAppCheck {
  @override
  Future<String?> getToken([bool? forceRefresh]) async => 'fake_app_check_token';
}

class FakeDio extends Fake implements Dio {
  Future<Response<Map<String, dynamic>>> Function(String path, dynamic data, Options? options)? postHandler;

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) async {
    if (postHandler != null) {
      final result = await postHandler!(path, data, options);
      return result as Response<T>;
    }
    throw UnimplementedError();
  }
}

void main() {
  late FakeDio fakeDio;
  late FakeFirebaseAuth fakeAuth;
  late FakeUser fakeUser;
  late FakeFirebaseAppCheck fakeAppCheck;
  late AiCreditService creditService;

  const testAppUser = AppUser(
    id: 'user_123',
    email: 'test@example.com',
    username: 'chef_test',
    displayName: 'Chef Test',
    subscriptionTier: SubscriptionTier.free,
    currentHouseholdId: 'house_123',
  );

  setUp(() {
    fakeDio = FakeDio();
    fakeAuth = FakeFirebaseAuth();
    fakeUser = FakeUser();
    fakeAppCheck = FakeFirebaseAppCheck();

    fakeAuth.mockUser = fakeUser;

    creditService = AiCreditService(
      dio: fakeDio,
      auth: fakeAuth,
      appCheck: fakeAppCheck,
    );
  });

  group('AiCreditService', () {
    test('returns denied if user is unauthenticated', () async {
      fakeAuth.mockUser = null;

      final result = await creditService.spend(
        user: testAppUser,
        action: AiCreditAction.recipeWebImport,
      );

      expect(result.allowed, isFalse);
      expect(result.reason, AiCreditDenialReason.unauthenticated);
    });

    test('returns allowed when backend approves spend', () async {
      fakeDio.postHandler = (path, data, options) async {
        return Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: path),
          data: {
            'allowed': true,
            'cost': 1,
            'accountId': 'user_123',
            'periodId': '2026-08',
            'ledgerId': 'ledger_1',
            'remainingMonthly': 9,
            'remainingDaily': 2,
          },
        );
      };

      final result = await creditService.spend(
        user: testAppUser,
        action: AiCreditAction.recipeWebImport,
      );

      expect(result.allowed, isTrue);
      expect(result.cost, 1);
      expect(result.remainingMonthly, 9);
      expect(result.spend?.ledgerId, 'ledger_1');
    });

    test('falls back gracefully in debug mode on network / CORS failure', () async {
      fakeDio.postHandler = (path, data, options) async {
        throw DioException(
          requestOptions: RequestOptions(path: path),
          type: DioExceptionType.connectionError,
          error: 'CORS XMLHttpRequest onError',
        );
      };

      final result = await creditService.spend(
        user: testAppUser,
        action: AiCreditAction.recipeWebImport,
      );

      expect(result.allowed, isTrue);
      expect(result.cost, 1);
      expect(result.remainingMonthly, 999);
    });

    test('does not mask HTTP 401/403 badResponse errors in debug mode', () async {
      fakeDio.postHandler = (path, data, options) async {
        throw DioException(
          requestOptions: RequestOptions(path: path),
          type: DioExceptionType.badResponse,
          response: Response<Map<String, dynamic>>(
            requestOptions: RequestOptions(path: path),
            statusCode: 401,
            data: {'error': 'App Check verification failed'},
          ),
        );
      };

      final result = await creditService.spend(
        user: testAppUser,
        action: AiCreditAction.recipeWebImport,
      );

      expect(result.allowed, isFalse);
      expect(result.reason, AiCreditDenialReason.unavailable);
    });
  });
}
