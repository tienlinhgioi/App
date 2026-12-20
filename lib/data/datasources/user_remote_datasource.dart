import 'package:shared_preferences/shared_preferences.dart';
import '../../core/cache/local_cache_db.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';

/// Gom toan bo endpoint nguoi dung, theo doi, lich su, binh luan, sticker/emoji, thong bao.
class UserRemoteDataSource {
  static const String userGuidKey = 'user_guid_v1';

  final ApiClient apiClient;
  final AppConfigService configService;
  final LocalCacheDb? cacheDb;

  UserRemoteDataSource({
    required this.apiClient,
    required this.configService,
    this.cacheDb,
  });

  String get _base => configService.current.apiAppPrefix;

  String get _userGuid => apiClient.prefs.getString(userGuidKey) ?? '';

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await apiClient.dio.post(
      '$_base/auth/token',
      data: {'email': email, 'password': password},
    );
    return (res.data is Map<String, dynamic>) ? res.data as Map<String, dynamic> : {};
  }

  Future<Map<String, dynamic>> getUserData() async {
    final res = await apiClient.dio.get('$_base/user/data');
    return (res.data is Map<String, dynamic>) ? res.data as Map<String, dynamic> : {};
  }

  /// Lay danh sach bo sticker/emoji (cache SQLite 12h giong ban goc).
  Future<List<dynamic>> getEmojis({bool forceRefresh = false}) async {
    const cacheKey = 'emojis';
    if (!forceRefresh && cacheDb != null) {
      final cached = await cacheDb!.getJson(cacheKey);
      if (cached is List) return cached;
    }
    final res = await apiClient.dio.get('$_base/comment/emojis');
    final list = res.data is List
        ? res.data as List
        : (res.data is Map && res.data['data'] is List ? res.data['data'] as List : const []);
    if (cacheDb != null && list.isNotEmpty) {
      await cacheDb!.setJson(cacheKey, list, ttl: const Duration(hours: 12));
    }
    return list;
  }

  /// Lay danh sach binh luan truyen / chapter (key khop ban goc: comic_id, chapter_id, page).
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
    final raw = res.data is List
        ? res.data as List
        : (res.data is Map && res.data['data'] is List ? res.data['data'] as List : const []);
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  /// Lay danh sach tra loi binh luan (key khop ban goc: comic_id, chapter_id, comment_id).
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
    final raw = res.data is List
        ? res.data as List
        : (res.data is Map && res.data['data'] is List ? res.data['data'] as List : const []);
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  /// Gui binh luan hoac tra loi (ho tro chu + sticker/emoji HTML giong ban goc).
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

  Future<void> toggleFollow(int comicId) async {
    await apiClient.dio.post('$_base/follow/follow', data: {'comicId': comicId});
  }

  Future<bool> isFollowed(int comicId) async {
    final res = await apiClient.dio.get(
      '$_base/follow/isfollowedcomic',
      queryParameters: {'comicId': comicId},
    );
    if (res.data is Map) {
      return res.data['isFollowed'] == true || res.data['followed'] == true;
    }
    return false;
  }

  Future<void> updateHistory({required int comicId, required int chapterId}) async {
    await apiClient.dio.post(
      '$_base/history/update',
      data: {'comicId': comicId, 'chapterId': chapterId},
    );
  }

  Future<void> reportChapter({required int chapterId, required String reason}) async {
    await apiClient.dio.post(
      '$_base/chapter/report',
      data: {'chapterId': chapterId, 'reason': reason},
    );
  }

  Future<List<dynamic>> getNotifications({int page = 1}) async {
    final res = await apiClient.dio.get('$_base/notification/list', queryParameters: {'page': page});
    if (res.data is Map && res.data['data'] is List) return res.data['data'] as List;
    return res.data is List ? res.data as List : const [];
  }

  Future<void> markAllNotificationsRead() async {
    await apiClient.dio.post('$_base/notification/markAllAsRead');
  }
}

extension UserRemotePrefsHelper on SharedPreferences {
  String get savedUserGuid => getString(UserRemoteDataSource.userGuidKey) ?? '';
}
