import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/cache/local_cache_db.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../data/models/detail_comic_model.dart';
import '../../locator.dart';
import 'comment_page.dart';
import 'genre_comics_page.dart';
import 'reader_page.dart';

class ComicDetailPage extends StatefulWidget {
  final int comicId;
  final String initialTitle;
  final String initialImageUrl;

  const ComicDetailPage({
    super.key,
    required this.comicId,
    required this.initialTitle,
    required this.initialImageUrl,
  });

  @override
  State<ComicDetailPage> createState() => _ComicDetailPageState();
}

class _ComicDetailPageState extends State<ComicDetailPage> {
  final _ds = sl<ComicRemoteDataSource>();
  final _userDs = sl<UserRemoteDataSource>();
  final _cacheDb = sl<LocalCacheDb>();

  DetailComicModel? _detail;
  bool _loading = true;
  bool _followed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _loadFollowState();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = _detail == null;
      _error = null;
    });
    try {
      final detail = await _ds.getDetailComic(widget.comicId, forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadFollowState() async {
    // Nguon that la server khi da dang nhap (ban goc cung uu tien isfollowedcomic).
    if (_userDs.isLogin) {
      try {
        final remote = await _userDs.isFollowed(widget.comicId);
        if (mounted) setState(() => _followed = remote);
        return;
      } catch (_) {
        // Fallback ve bookmark local.
      }
    }
    final cached = await _cacheDb.getJson('local_bookmarks_v1', allowExpired: true);
    if (cached is List) {
      final exists = cached.any((e) => e is Map && '${e['id']}' == '${widget.comicId}');
      if (mounted) setState(() => _followed = exists);
    }
  }

  Future<void> _toggleFollow() async {
    final next = !_followed;
    setState(() => _followed = next);
    final raw = await _cacheDb.getJson('local_bookmarks_v1', allowExpired: true);
    final list = (raw is List)
        ? raw.whereType<Map<String, dynamic>>().where((e) => '${e['id']}' != '${widget.comicId}').toList()
        : <Map<String, dynamic>>[];
    if (next) {
      list.insert(0, {
        'id': widget.comicId,
        'name': _detail?.name ?? widget.initialTitle,
        'imageUrl': _detail?.imageUrl.isNotEmpty == true ? _detail!.imageUrl : widget.initialImageUrl,
      });
    }
    await _cacheDb.setJson('local_bookmarks_v1', list, ttl: const Duration(days: 365));
    try {
      await _userDs.toggleFollow(widget.comicId);
    } catch (_) {
      // Van giu bookmark local neu chua dang nhap
    }
  }

  void _openChapter(int chapterId) {
    final detail = _detail;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          chapterId: chapterId.toString(),
          comicId: widget.comicId,
          comicName: detail?.name ?? widget.initialTitle,
          comicImageUrl: detail?.imageUrl.isNotEmpty == true ? detail!.imageUrl : widget.initialImageUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(detail?.name ?? widget.initialTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Thông tin'),
              Tab(text: 'Bình luận'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null && detail == null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!),
                            const SizedBox(height: 12),
                            FilledButton(onPressed: () => _load(forceRefresh: true), child: const Text('Thử lại')),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _load(forceRefresh: true),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: CachedNetworkImage(
                                    imageUrl: detail?.imageUrl.isNotEmpty == true
                                        ? detail!.imageUrl
                                        : widget.initialImageUrl,
                                    width: 112,
                                    height: 158,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 320,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        detail?.name ?? widget.initialTitle,
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 6),
                                      if (detail != null)
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 4,
                                          children: [
                                            if (detail.statusText.isNotEmpty)
                                              Text(detail.statusText, style: const TextStyle(fontSize: 12, color: Colors.amber)),
                                            if (detail.viewCount.isNotEmpty)
                                              Text('👁 ${detail.viewCount}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                                            if (detail.followCount > 0)
                                              Text('❤ ${detail.followCount}', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                                          ],
                                        ),
                                      const SizedBox(height: 8),
                                      if (detail != null && detail.genres.isNotEmpty)
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: detail.genres
                                              .map((g) => ActionChip(
                                                    label: Text(g.name, style: const TextStyle(fontSize: 11)),
                                                    visualDensity: VisualDensity.compact,
                                                    onPressed: () => Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder: (_) => GenreComicsPage(genreId: g.id, genreName: g.name),
                                                      ),
                                                    ),
                                                  ))
                                              .toList(),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (detail != null && detail.chapters.isNotEmpty)
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () => _openChapter(detail.chapters.last.id),
                                      icon: const Icon(Icons.menu_book_rounded),
                                      label: const Text('Đọc từ đầu'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FilledButton.tonalIcon(
                                      onPressed: () => _openChapter(detail.chapters.first.id),
                                      icon: const Icon(Icons.bolt_rounded),
                                      label: const Text('Mới nhất'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton.filledTonal(
                                    onPressed: _toggleFollow,
                                    icon: Icon(_followed ? Icons.favorite : Icons.favorite_border, color: _followed ? Colors.redAccent : null),
                                    tooltip: _followed ? 'Bỏ theo dõi' : 'Theo dõi',
                                  ),
                                ],
                              ),
                            const SizedBox(height: 14),
                            if (detail != null) ...[
                              Text(detail.description, style: const TextStyle(height: 1.45)),
                              const SizedBox(height: 20),
                              Text(
                                'Danh sách chương (${detail.chapters.length})',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              ...detail.chapters.map(
                                (ch) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(ch.title),
                                  subtitle: ch.time.isNotEmpty ? Text(ch.time) : null,
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => _openChapter(ch.id),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
            CommentPage(
              comicId: widget.comicId,
              embedded: true,
            ),
          ],
        ),
      ),
    );
  }
}
