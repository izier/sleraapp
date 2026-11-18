import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_constants.dart';

class DioClient {
  DioClient({Dio? dio}) : dio = dio ?? createDio();

  final Dio dio;

  /// Creates a configured [Dio] instance with standard timeouts and keep-alive headers.
  static Dio createDio({Duration? timeout}) {
    final effectiveTimeout = timeout ?? ApiConstants.timeout;
    return Dio(
      BaseOptions(
        connectTimeout: effectiveTimeout,
        receiveTimeout: effectiveTimeout,
        sendTimeout: kIsWeb ? null : effectiveTimeout,
        headers: {
          if (!kIsWeb) 'Connection': 'keep-alive',
          'Accept': 'application/json',
        },
      ),
    );
  }
}

final appDioProvider = Provider<Dio>((ref) {
  return DioClient.createDio();
});

