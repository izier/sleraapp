import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Persists a per-device random token and computes a lightweight fingerprint
/// used server-side by Slera Cloud Functions to harden guest 1-use AI quotas.
class GuestDeviceIdentity {
  GuestDeviceIdentity._();

  static const _tokenKey = 'slera_guest_device_token_v1';
  static String? _cachedToken;
  static String? _cachedFingerprint;

  static Future<String> deviceToken() async {
    if (_cachedToken != null) return _cachedToken!;
    try {
      if (Hive.isBoxOpen('settings')) {
        final box = Hive.box('settings');
        final existing = box.get(_tokenKey)?.toString();
        if (existing != null && existing.length >= 12) {
          _cachedToken = existing;
          return existing;
        }
        final generated = _generateToken();
        await box.put(_tokenKey, generated);
        _cachedToken = generated;
        return generated;
      }
    } catch (_) {}
    final fallback = _generateToken();
    _cachedToken = fallback;
    return fallback;
  }

  static String fingerprint() {
    if (_cachedFingerprint != null) return _cachedFingerprint!;
    final view = PlatformDispatcher.instance.views.isNotEmpty
        ? PlatformDispatcher.instance.views.first
        : null;
    final parts = [
      kIsWeb ? 'web' : defaultTargetPlatform.name,
      PlatformDispatcher.instance.locale.toLanguageTag(),
      DateTime.now().timeZoneName,
      DateTime.now().timeZoneOffset.inMinutes.toString(),
      view != null
          ? '${view.physicalSize.width.round()}x${view.physicalSize.height.round()}@${view.devicePixelRatio.toStringAsFixed(2)}'
          : '0x0',
    ].join('|');
    final digest = sha256.convert(utf8.encode(parts)).toString().substring(0, 32);
    _cachedFingerprint = 'fp_$digest';
    return _cachedFingerprint!;
  }

  static Future<Map<String, String>> headers() async {
    final token = await deviceToken();
    return {
      'X-Device-Token': token,
      'X-Device-Fingerprint': fingerprint(),
    };
  }

  static String _generateToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return 'dt_$hex';
  }
}
