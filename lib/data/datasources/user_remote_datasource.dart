import 'package:shared_preferences/shared_preferences.dart';
import '../../core/cache/local_cache_db.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';

/// Gom toan bo endpoint nguoi dung, theo doi, lich su, binh luan, coin, thong bao.
/// Contract duoc doi chieu voi ban goc NetTruyen 1.1.2 (user_remote_datasource.dart).
class UserRemoteDataSource {
  static const String userGuidKey = 'user_guid_v1';
  static const String _cacheKeyUserData = 'user_data';
  static const String _cacheKeyCoinStatus = 'coin_status';

  final ApiClient apiClient;
  final AppConfigService configService;
  final LocalCacheDb? cacheDb;

  UserRemoteDataSource({
    required this.apiClient,
    required this.configService,
    this.cacheDb,
  });

  String get _base => configService.current.apiAppPrefix;

  String get _token => apiClient.prefs.getString(ApiClient.tokenKey) ?? '';

  /// Ban goc gui userguid = access_token da luu (khong dung Authorization header).
  String get _userGuid {
    final guid = apiClient.prefs.getString(userGuidKey) ?? '';
    return guid.isNotEmpty ? guid : _token;
  }

  bool get isLogin => _userGuid.isNotEmpty;

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  List<dynamic> _asList(dynamic data) {
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'] as List;
    return const [];
  }

  Future<void> _saveToken(Map<String, dynamic> res) async {
    final token = (res['access_token'] ?? res['token'] ?? res['userguid'] ?? '').toString();
    final guid = (res['userguid'] ?? res['guid'] ?? token).toString();
    if (token.isNotEmpty) await apiClient.prefs.setString(ApiClient.tokenKey, token);
    if (guid.isNotEmpty) await apiClient.prefs.setString(userGuidKey, guid);
  }

  /// Dang nhap bang email/mat khau (grant_type = password nhu ban goc).
  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await apiClient.dio.post(
      '$_base/auth/token',
      data: {
        'grant_type': 'password',
        'username': email,
        'email': email,
        'password': password,
      },
    );
    final data = _asMap(res.data);
    if ((data['status'] == true || data['access_token'] != null || data['token'] != null)) {
      await _saveToken(data);
    }
    return data;
  }

  /// Dang nhap Google (can auth_code tu google_sign_in; de san endpoint).
  Future<Map<String, dynamic>> loginGoogle(String authCode) async {
    final res = await apiClient.dio.post(
      '$_base/auth/google',
      data: {
        'grant_type': 'authorization_code',
        'social': 'google',
        'auth_code': authCode,
      },
    );
    final data = _asMap(res.data);
    await _saveToken(data);
    return data;
  }

  Future<void> logout() async {
    if (isLogin) {
      try {
        await apiClient.dio.post('$_base/auth/logout', data: {'userguid': _userGuid});
      } catch (_) {
        // Luon xoa local du server loi.
      }
    }
    await apiClient.prefs.remove(ApiClient.tokenKey);
    await apiClient.prefs.remove(userGuidKey);
  }

  Future<Map<String, dynamic>> getUserData({bool forceRefresh = false}) async {
    if (!forceRefresh && cacheDb != null) {
      final cached = await cacheDb!.getJson(_cacheKeyUserData);
      if (cached is Map) return _asMap(cached);
    }
    final res = await apiClient.dio.get(
      '$_base/user/data',
      queryParameters: {'userguid': _userGuid},
    );
    final data = _asMap(res.data);
    if (data.isNotEmpty && cacheDb != null) {
      await cacheDb!.setJson(_cacheKeyUserData, data, ttl: const Duration(hours: 6));
    }
    return data;
  }

  /// Cap nhat ten/gender/level_type (key khop ban goc).
  Future<Map<String, dynamic>> userUpdate({
    required String name,
    required String gender,
    required String levelType,
  }) async {
    final res = await apiClient.dio.post(
      '$_base/user/update',
      data: {
        'access_token': _token,
        'name': name,
        'gender': gender,
        'level_type': levelType,
      },
    );
    final data = _asMap(res.data);
    if (data.isNotEmpty && cacheDb != null) {
      await cacheDb!.removeJson(_cacheKeyUserData);
    }
    return data;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await apiClient.dio.post(
      '$_base/user/changePass',
      data: {
        'access_token': _token,
        'pass': currentPassword,
        'newpass': newPassword,
      },
    );
    return _asMap(res.data);
  }

  // ---- Linh thach (coin): status / logs / checkin / spin --------------------
  Future<Map<String, dynamic>> coinStatus({bool forceRefresh = false}) async {
    if (!forceRefresh && cacheDb != null) {
      final cached = await cacheDb!.getJson(_cacheKeyCoinStatus);
      if (cached is Map) return _asMap(cached);
    }
    final res = await apiClient.dio.post(
      '$_base/coin/status',
      data: {'userguid': _userGuid},
    );
    final data = _asMap(res.data);
    if (data.isNotEmpty && cacheDb != null) {
      await cacheDb!.setJson(_cacheKeyCoinStatus, data, ttl: const Duration(minutes: 5));
    }
    return data;
  }

  Future<List<dynamic>> coinLogs() async {
    final res = await apiClient.dio.post(
      '$_base/coin/logs',
      data: {'userguid': _userGuid},
    );
    final data = _asMap(res.data);
    return _asList(data['logs'] ?? data['data'] ?? res.data);
  }

  Future<Map<String, dynamic>> coinCheckin() async {
    final res = await apiClient.dio.post(
      '$_base/coin/checkin',
      data: {'userguid': _userGuid},
    );
    if (cacheDb != null) await cacheDb!.removeJson(_cacheKeyCoinStatus);
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> coinSpin() async {
    final res = await apiClient.dio.post(
      '$_base/coin/spin',
      data: {'userguid': _userGuid},
    );
    if (cacheDb != null) await cacheDb!.removeJson(_cacheKeyCoinStatus);
    return _asMap(res.data);
  }

  // ---- Theo doi / lich su -------------------------------------------------
  Future<void> toggleFollow(int comicId) async {
    await apiClient.dio.post('$_base/follow/follow', data: {
      'userguid': _userGuid,
      'comicId': comicId,
    });
  }

  Future<bool> isFollowed(int comicId) async {
    final res = await apiClient.dio.get(
      '$_base/follow/isfollowedcomic',
      queryParameters: {'userguid': _userGuid, 'comicId': comicId},
    );
    final data = _asMap(res.data);
    return data['isFollowed'] == true ||
        data['followed'] == true ||
        data['status'] == true;
  }

  Future<List<dynamic>> getFollowList({int page = 1}) async {
    final res = await apiClient.dio.get(
      '$_base/follow/list',
      queryParameters: {'userguid': _userGuid, 'page': page},
    );
    return _asList(res.data);
  }

  /// QUAN TRONG: day la endpoint cap exp/coin phia server.
  /// Ban goc gui {userguid, comicid, chapterid} (chu thuong) va duoc goi
  /// moi lan mo/chuyen chapter. Sai key => server khong cong exp.
  Future<bool> updateHistory({
    required int comicId,
    required int chapterId,
  }) async {
    if (chapterId <= 0) return false;
    final res = await apiClient.dio.post(
      '$_base/history/update',
      data: {
        'userguid': _userGuid,
        'comicid': comicId,
        'chapterid': chapterId,
      },
    );
    final data = _asMap(res.data);
    return data['status'] == true || res.statusCode != null && res.statusCode! < 400;
  }

  Future<List<dynamic>> getHistory({int page = 1}) async {
    final res = await apiClient.dio.get(
      '$_base/history/list',
      queryParameters: {'userguid': _userGuid, 'page': page},
    );
    return _asList(res.data);
  }

  Future<void> reportChapter({required int chapterId, required String reason}) async {
    await apiClient.dio.post(
      '$_base/chapter/report',
      data: {
        'userguid': _userGuid,
        'chapter_id': chapterId,
        'content': reason,
      },
    );
  }

  // ---- Binh luan / sticker -----------------------------------------------
  Future<List<dynamic>> getEmojis({bool forceRefresh = false}) async {
    const cacheKey = 'emojis';
    if (!forceRefresh && cacheDb != null) {
      final cached = await cacheDb!.getJson(cacheKey);
      if (cached is List) return cached;
    }
    final res = await apiClient.dio.get('$_base/comment/emojis');
    final list = _asList(res.data);
    if (cacheDb != null && list.isNotEmpty) {
      await cacheDb!.setJson(cacheKey, list, ttl: const Duration(hours: 12));
    }
    return list;
  }

  Future<List<Map<String, dynamic>>> getCommentList({
    required int comicId,
    int chapterId = 0,
    int page = 1,
  }) async {
    final res = await apiClient.dio.get(
      '$_base/comment/list',
      queryParameters: {
        'comic_id': comicId,
        'chapter_id': chapterId,
        'page': page,
      },
    );
    return _asList(res.data).whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Map<String, dynamic>>> getCommentReplyList({
    required int comicId,
    required int commentId,
    int chapterId = 0,
  }) async {
    final res = await apiClient.dio.get(
      '$_base/comment/listReply',
      queryParameters: {
        'comic_id': comicId,
        'chapter_id': chapterId,
        'comment_id': commentId,
      },
    );
    return _asList(res.data).whereType<Map<String, dynamic>>().toList();
  }

  Future<bool> addComment({
    required int comicId,
    required String content,
    int chapterId = 0,
    int parentId = 0,
    int mentionId = 0,
    String? userGuid,
  }) async {
    final res = await apiClient.dio.post(
      '$_base/comment/add',
      data: {
        'userguid': userGuid ?? _userGuid,
        'comic_id': comicId,
        'chapter_id': chapterId,
        'content': content,
        'parent_id': parentId,
        'mention_id': mentionId,
      },
    );
    return res.statusCode == 200 || res.statusCode == 201;
  }

  // ---- Thong bao ---------------------------------------------------------
  Future<List<dynamic>> getNotifications({int page = 1}) async {
    final res = await apiClient.dio.get(
      '$_base/notification/list',
      queryParameters: {'userguid': _userGuid, 'page': page},
    );
    return _asList(res.data);
  }

  Future<void> markNotificationRead(String notificationId) async {
    await apiClient.dio.post(
      '$_base/notification/markAsRead',
      data: {'userguid': _userGuid, 'id': notificationId},
    );
  }

  Future<void> markAllNotificationsRead() async {
    await apiClient.dio.post(
      '$_base/notification/markAllAsRead',
      data: {'userguid': _userGuid},
    );
  }
}

extension UserRemotePrefsHelper on SharedPreferences {
  String get savedUserGuid => getString(UserRemoteDataSource.userGuidKey) ?? '';
}
