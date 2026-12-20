import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Thay the CacheManager cu (von luu nguyen JSON lon vao SharedPreferences gay giat lag).
/// Su dung SQLite voi TTL + chi doc/ghi dung key can thiet.
class LocalCacheDb {
  static const String _dbName = 'comic_reader_cache_v1.db';
  static const int _dbVersion = 1;
  static const String _tableCache = 'api_cache';
  static const String _tableHistory = 'reading_history';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableCache (
            cache_key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            expires_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE $_tableHistory (
            comic_id INTEGER PRIMARY KEY,
            comic_name TEXT NOT NULL,
            image_url TEXT NOT NULL,
            chapter_id INTEGER NOT NULL,
            chapter_name TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> setJson(
    String key,
    Object data, {
    Duration ttl = const Duration(minutes: 15),
  }) async {
    final db = await database;
    final expiresAt = DateTime.now().add(ttl).millisecondsSinceEpoch;
    await db.insert(
      _tableCache,
      {
        'cache_key': key,
        'payload': jsonEncode(data),
        'expires_at': expiresAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Tra ve null neu khong co hoac da het han (neu [allowExpired] = false).
  Future<dynamic> getJson(String key, {bool allowExpired = false}) async {
    final db = await database;
    final rows = await db.query(
      _tableCache,
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final expiresAt = row['expires_at'] as int;
    if (!allowExpired && DateTime.now().millisecondsSinceEpoch > expiresAt) {
      return null;
    }
    try {
      return jsonDecode(row['payload'] as String);
    } catch (_) {
      return null;
    }
  }

  /// Xoa 1 key cache (dung khi can lam moi ngay, vi du sau checkin/quay linh thach).
  Future<void> removeJson(String key) async {
    final db = await database;
    await db.delete(_tableCache, where: 'cache_key = ?', whereArgs: [key]);
  }

  Future<void> clearExpired() async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.delete(_tableCache, where: 'expires_at < ?', whereArgs: [now]);
  }

  Future<void> clearAllCache() async {
    final db = await database;
    await db.delete(_tableCache);
  }

  Future<void> upsertLocalHistory({
    required int comicId,
    required String comicName,
    required String imageUrl,
    required int chapterId,
    required String chapterName,
  }) async {
    final db = await database;
    await db.insert(
      _tableHistory,
      {
        'comic_id': comicId,
        'comic_name': comicName,
        'image_url': imageUrl,
        'chapter_id': chapterId,
        'chapter_name': chapterName,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getLocalHistory({int limit = 50}) async {
    final db = await database;
    return db.query(
      _tableHistory,
      orderBy: 'updated_at DESC',
      limit: limit,
    );
  }
}
