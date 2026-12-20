import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1 instance Dio duy nhat cho toan app:
/// - Gan Bearer token tu dong neu user da dang nhap
/// - Tu dong retry 1 lan khi timeout / 5xx (khong retry neu bi CancelToken huy)
/// - Chi log o debug mode (bo print() trong release)
class ApiClient {
  static const String tokenKey = 'auth_token_v1';

  final Dio dio;
  final SharedPreferences prefs;

  ApiClient({required this.prefs})
      : dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 12),
            sendTimeout: const Duration(seconds: 10),
            headers: const {
              'Accept': 'application/json',
            },
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = prefs.getString(tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (kDebugMode) {
            debugPrint('→ ${options.method} ${options.uri}');
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final req = err.requestOptions;
          final alreadyRetried = req.extra['retried'] == true;
          final shouldRetry = !alreadyRetried &&
              err.type != DioExceptionType.cancel &&
              (err.type == DioExceptionType.connectionTimeout ||
                  err.type == DioExceptionType.receiveTimeout ||
                  (err.response?.statusCode ?? 0) >= 500);

          if (shouldRetry) {
            req.extra['retried'] = true;
            try {
              final res = await dio.fetch(req);
              return handler.resolve(res);
            } catch (_) {
              // Fall through to original error
            }
          }
          handler.next(err);
        },
      ),
    );
  }
}
