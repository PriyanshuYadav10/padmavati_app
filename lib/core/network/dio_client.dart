import 'package:dio/dio.dart';

import '../constants/api_constants.dart';

/// Configured Dio instance. A placeholder auth interceptor is included so a
/// JWT can be attached later when backend auth is switched on.
class DioClient {
  DioClient._();

  static Dio create({String? authToken}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Auth is disabled for now; ready for the future.
          if (authToken != null && authToken.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $authToken';
          }
          handler.next(options);
        },
      ),
    );

    return dio;
  }
}
