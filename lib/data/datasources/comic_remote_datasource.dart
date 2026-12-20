import 'package:dio/dio.dart';
import '../../core/cache/local_cache_db.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/failure.dart';
import '../../core/network/api_client.dart';
import '../models/chapter_model.dart';
import '../models/comic_model.dart';
import '../models/detail_comic_model.dart';
import '../models/genre_model.dart';

class ComicRemoteDataSource {
  final ApiClient apiClient;
  final AppConfigService configService;
  final LocalCacheDb cacheDb;

  ComicRemoteDataSource({
    required this.apiClient,
    required this.configService,
    required this.cacheDb,
  });

  Future<String> _ensureBase() async {
    if (!configService.current.isValid) {
      configService.loadCached();
    }
    if (!configService.current.isValid) {
      await configService.refresh();
    }
    if (!configService.current.isValid) {
      throw const ConnectionFailure('Chưa lấy được cấu hình API. Kiểm tra kết nối mạng.');
    }
    return configService.current.apiAppPrefix;
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      if (data['data'] is List) return data['data'] as List;
      if (data['comics'] is List) return data['comics'] as List;
      if (data['genres'] is List) return data['genres'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _extractMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      }
      return data;
    }
    return const {};
  }

  Future<List<ComicModel>> getComics({int page = 1, bool forceRefresh = false}) async {
    final cacheKey = 'comics_list_p$page';
    if (!forceRefresh) {
      final cached = await cacheDb.getJson(cacheKey);
      if (cached is List) {
        return cached.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
      }
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get('$base/comic/list', queryParameters: {'page': page});
      final list = _extractList(res.data)
          .whereType<Map<String, dynamic>>()
          .map(ComicModel.fromJson)
          .toList();
      await cacheDb.setJson(
        cacheKey,
        list.map((e) => e.toJson()).toList(),
        ttl: const Duration(minutes: 10),
      );
      return list;
    } on DioException catch (e) {
      final stale = await cacheDb.getJson(cacheKey, allowExpired: true);
      if (stale is List) {
        return stale.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
      }
      throw _mapDioError(e);
    }
  }

  Future<List<ComicModel>> getPopularComics({bool forceRefresh = false}) async {
    const cacheKey = 'comics_popular';
    if (!forceRefresh) {
      final cached = await cacheDb.getJson(cacheKey);
      if (cached is List) {
        return cached.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
      }
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get('$base/comic/popular');
      final list = _extractList(res.data)
          .whereType<Map<String, dynamic>>()
          .map(ComicModel.fromJson)
          .toList();
      await cacheDb.setJson(
        cacheKey,
        list.map((e) => e.toJson()).toList(),
        ttl: const Duration(minutes: 20),
      );
      return list;
    } on DioException catch (e) {
      final stale = await cacheDb.getJson(cacheKey, allowExpired: true);
      if (stale is List) {
        return stale.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
      }
      throw _mapDioError(e);
    }
  }

  /// Danh sach nang cao theo bo loc cua ban goc (/comic/listadv):
  /// gender=boy/girl, sort, status, title, genres.
  Future<List<ComicModel>> getComicsAdvanced({
    int page = 1,
    String? gender,
    String? sort,
    String? status,
    String? title,
    String? genres,
    bool forceRefresh = false,
  }) async {
    final params = <String, dynamic>{'page': page};
    if (gender != null && gender.isNotEmpty) params['gender'] = gender;
    if (sort != null && sort.isNotEmpty) params['sort'] = sort;
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (title != null && title.isNotEmpty) params['title'] = title;
    if (genres != null && genres.isNotEmpty) params['genres'] = genres;

    final cacheKey = 'comics_adv_${params.values.join('_')}';
    if (!forceRefresh) {
      final cached = await cacheDb.getJson(cacheKey);
      if (cached is List) {
        return cached.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
      }
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get(
        '$base/comic/listadv',
        queryParameters: params,
      );
      final list = _extractList(res.data)
          .whereType<Map<String, dynamic>>()
          .map(ComicModel.fromJson)
          .toList();
      await cacheDb.setJson(
        cacheKey,
        list.map((e) => e.toJson()).toList(),
        ttl: const Duration(minutes: 10),
      );
      return list;
    } on DioException catch (e) {
      final stale = await cacheDb.getJson(cacheKey, allowExpired: true);
      if (stale is List) {
        return stale.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
      }
      throw _mapDioError(e);
    }
  }

  Future<List<GenreModel>> getGenres({bool forceRefresh = false}) async {
    const cacheKey = 'genres_all';
    if (!forceRefresh) {
      final cached = await cacheDb.getJson(cacheKey);
      if (cached is List) {
        return cached.whereType<Map<String, dynamic>>().map(GenreModel.fromJson).toList();
      }
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get('$base/genre/list');
      final list = _extractList(res.data)
          .whereType<Map<String, dynamic>>()
          .map(GenreModel.fromJson)
          .toList();
      await cacheDb.setJson(
        cacheKey,
        list.map((e) => e.toJson()).toList(),
        ttl: const Duration(hours: 6),
      );
      return list;
    } on DioException catch (e) {
      final stale = await cacheDb.getJson(cacheKey, allowExpired: true);
      if (stale is List) {
        return stale.whereType<Map<String, dynamic>>().map(GenreModel.fromJson).toList();
      }
      throw _mapDioError(e);
    }
  }

  Future<List<ComicModel>> getComicsByGenre(int genreId, {int page = 1}) async {
    final cacheKey = 'genre_${genreId}_p$page';
    final cached = await cacheDb.getJson(cacheKey);
    if (cached is List) {
      return cached.whereType<Map<String, dynamic>>().map(ComicModel.fromJson).toList();
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get(
        '$base/genre',
        queryParameters: {'genreId': genreId, 'page': page},
      );
      final list = _extractList(res.data)
          .whereType<Map<String, dynamic>>()
          .map(ComicModel.fromJson)
          .toList();
      await cacheDb.setJson(
        cacheKey,
        list.map((e) => e.toJson()).toList(),
        ttl: const Duration(minutes: 10),
      );
      return list;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<DetailComicModel> getDetailComic(int comicId, {bool forceRefresh = false}) async {
    final cacheKey = 'comic_detail_$comicId';
    if (!forceRefresh) {
      final cached = await cacheDb.getJson(cacheKey);
      if (cached is Map<String, dynamic>) {
        return DetailComicModel.fromJson(cached);
      }
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get('$base/comic/detail/$comicId');
      final model = DetailComicModel.fromJson(_extractMap(res.data));
      await cacheDb.setJson(
        cacheKey,
        model.toJson(),
        ttl: const Duration(minutes: 10),
      );
      return model;
    } on DioException catch (e) {
      final stale = await cacheDb.getJson(cacheKey, allowExpired: true);
      if (stale is Map<String, dynamic>) {
        return DetailComicModel.fromJson(stale);
      }
      throw _mapDioError(e);
    }
  }

  Future<ChapterContentModel> getChapter(String chapterId) async {
    final cacheKey = 'chapter_$chapterId';
    final cached = await cacheDb.getJson(cacheKey);
    if (cached is Map<String, dynamic>) {
      return ChapterContentModel.fromJson(cached);
    }

    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get('$base/chapter/detail/$chapterId');
      final model = ChapterContentModel.fromJson(_extractMap(res.data));
      await cacheDb.setJson(
        cacheKey,
        model.toJson(),
        ttl: const Duration(hours: 2),
      );
      return model;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<List<ComicModel>> searchComics(
    String keyword, {
    int page = 1,
    CancelToken? cancelToken,
  }) async {
    final base = await _ensureBase();
    try {
      final res = await apiClient.dio.get(
        '$base/search',
        queryParameters: {'keyword': keyword, 'page': page},
        cancelToken: cancelToken,
      );
      return _extractList(res.data)
          .whereType<Map<String, dynamic>>()
          .map(ComicModel.fromJson)
          .toList();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw const CancelledFailure();
      }
      throw _mapDioError(e);
    }
  }

  Failure _mapDioError(DioException e) {
    if (e.type == DioExceptionType.cancel) {
      return const CancelledFailure();
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const ConnectionFailure();
    }
    return ServerFailure(e.message ?? 'Lỗi máy chủ (${e.response?.statusCode ?? '-'})');
  }
}
