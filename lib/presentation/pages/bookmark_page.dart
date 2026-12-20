import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/cache/local_cache_db.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';
import 'comic_detail_page.dart';
import 'history_page.dart';

/// Bookmark giong ban goc: gom 2 tab Theo doi & Lich su doc.
class BookmarkPage extends StatefulWidget {
  const BookmarkPage({super.key});

  @override
  State<BookmarkPage> createState() => _BookmarkPageState();
}

class _BookmarkPageState extends State<BookmarkPage> {
  final _cacheDb = sl<LocalCacheDb>();
  final _userDs = sl<UserRemoteDataSource>();
  List<Map<String, dynamic>> _bookmarks = const [];

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    final cached = await _cacheDb.getJson('local_bookmarks_v1', allowExpired: true);
    final local = (cached is List)
        ? cached.whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];
    if (!mounted) return;
    setState(() => _bookmarks = local);

    // Dong bo danh sach theo doi tu server (ban goc /follow/list).
    if (!_userDs.isLogin) return;
    try {
      final remote = await _userDs.getFollowList();
      final merged = <String, Map<String, dynamic>>{
        for (final b in local) '${b['id'] ?? 0}': b,
      };
      for (final item in remote) {
        final raw = item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{};
        final comic = raw['comic'] is Map
            ? Map<String, dynamic>.from(raw['comic'] as Map)
            : raw;
        final id = '${comic['id'] ?? comic['comicId'] ?? 0}';
        if (id == '0') continue;
        merged[id] = {
          'id': comic['id'] ?? comic['comicId'],
          'name': comic['name'] ?? comic['title'] ?? '',
          'imageUrl': comic['imageUrl'] ?? comic['thumbnail'] ?? comic['image'] ?? '',
        };
      }
      final list = merged.values.toList();
      await _cacheDb.setJson('local_bookmarks_v1', list, ttl: const Duration(days: 365));
      if (mounted) setState(() => _bookmarks = list);
    } catch (_) {
      // Giu danh sach local neu server loi.
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bookmark'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Theo dõi'),
              Tab(text: 'Lịch sử'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _bookmarks.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Chưa có truyện theo dõi.\nMở một truyện và bấm nút Theo dõi để lưu tại đây.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadBookmarks,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _bookmarks.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final b = _bookmarks[i];
                        final id = int.tryParse('${b['id'] ?? 0}') ?? 0;
                        final name = (b['name'] ?? '').toString();
                        final imageUrl = (b['imageUrl'] ?? '').toString();
                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: imageUrl,
                              width: 46,
                              height: 64,
                              fit: BoxFit.cover,
                              memCacheWidth: 160,
                            ),
                          ),
                          title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ComicDetailPage(
                                comicId: id,
                                initialTitle: name,
                                initialImageUrl: imageUrl,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
            const HistoryPage(embedded: true),
          ],
        ),
      ),
    );
  }
}
