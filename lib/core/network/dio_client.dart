import 'package:dio/dio.dart';
import '../constants/api_constants.dart';

class DioClient {
  DioClient({Dio? dio})
      : dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: ApiConstants.timeout,
                receiveTimeout: ApiConstants.timeout,
              ),
            );
  final Dio dio;
}
