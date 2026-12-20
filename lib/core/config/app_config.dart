import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cau hinh dong an toan: khong dung `static late` de tranh LateInitializationError.
/// Luon co cache cuc bo + fallback mac dinh de mo app khong bi block/crash khi mat mang.
class AppConfig {
  final String apiBaseUrl;
  final String websiteUrl;

  const AppConfig({
    required this.apiBaseUrl,
    required this.websiteUrl,
  });

  String get apiAppPrefix {
    final clean = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (clean.endsWith('/api/app')) return clean;
    return '$clean/api/app';
  }

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final api = (json['api'] ?? '').toString().trim().replaceAll(RegExp(r'/+$'), '');
    final website = (json['website'] ?? '').toString().trim().replaceAll(RegExp(r'/+$'), '');
    return AppConfig(
      apiBaseUrl: api,
      websiteUrl: website,
    );
  }

  Map<String, dynamic> toJson() => {
        'api': apiBaseUrl,
        'website': websiteUrl,
      };

  static const AppConfig defaultConfig = AppConfig(
    apiBaseUrl: 'https://nettruyen17s.com/api/app',
    websiteUrl: 'https://nettruyen17s.com',
  );

  bool get isValid => apiBaseUrl.startsWith('http');
}

class AppConfigService {
  static const String _cacheKey = 'app_config_cache_v2';
  static const String _remoteConfigUrl =
      'https://gist.github.com/NetTruyenOfficial/63b204407d5a8fda2a83a39e6e294e46/raw';

  final Dio _dio;
  final SharedPreferences _prefs;

  AppConfig _current = AppConfig.defaultConfig;
  AppConfig get current => _current;

  AppConfigService({
    required Dio dio,
    required SharedPreferences prefs,
  })  : _dio = dio,
        _prefs = prefs;

  /// Doc cache truoc (tuc thi), tranh block man hinh splash.
  AppConfig loadCached() {
    final raw = _prefs.getString(_cacheKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final cfg = AppConfig.fromJson(decoded);
        if (cfg.isValid) {
          _current = cfg;
        }
      } catch (_) {
        // Bo qua cache loi
      }
    }
    return _current;
  }

  /// Cap nhat config tu server (co try/catch, khong lam crash app).
  Future<AppConfig> refresh({Duration timeout = const Duration(seconds: 8)}) async {
    try {
      final response = await _dio.get<String>(
        _remoteConfigUrl,
        options: Options(
          sendTimeout: timeout,
          receiveTimeout: timeout,
          responseType: ResponseType.plain,
        ),
      );
      if (response.statusCode == 200 && response.data != null) {
        final decoded = jsonDecode(response.data!) as Map<String, dynamic>;
        final cfg = AppConfig.fromJson(decoded);
        if (cfg.isValid && !cfg.apiBaseUrl.contains('ntapis.shop')) {
          _current = cfg;
          await _prefs.setString(_cacheKey, jsonEncode(cfg.toJson()));
          return cfg;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AppConfigService.refresh failed: $e');
      }
    }
    return _current;
  }
}
