import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/detail_comic_model.dart';
import '../../locator.dart';
import 'comment_page.dart';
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
  DetailComicModel? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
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
                                    width: 110,
                                    height: 155,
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
                                      const SizedBox(height: 8),
                                      if (detail != null && detail.genres.isNotEmpty)
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: detail.genres
                                              .map((g) => Chip(
                                                    label: Text(g.name, style: const TextStyle(fontSize: 11)),
                                                    visualDensity: VisualDensity.compact,
                                                  ))
                                              .toList(),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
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
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ReaderPage(
                                          chapterId: ch.id.toString(),
                                          comicId: widget.comicId,
                                          comicName: detail.name,
                                          comicImageUrl: detail.imageUrl,
                                        ),
                                      ),
                                    );
                                  },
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
