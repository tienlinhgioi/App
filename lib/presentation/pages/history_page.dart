import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/cache/local_cache_db.dart';
import '../../locator.dart';
import 'reader_page.dart';

class HistoryPage extends StatefulWidget {
  final bool embedded;
  const HistoryPage({super.key, this.embedded = false});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _cacheDb = sl<LocalCacheDb>();
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await _cacheDb.getLocalHistory();
    if (!mounted) return;
    setState(() {
      _items = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = _loading
        ? const Center(child: CircularProgressIndicator())
        : _items.isEmpty
            ? const Center(child: Text('Chưa có lịch sử đọc truyện'))
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final item = _items[i];
                    final comicId = item['comic_id'] as int;
                    final comicName = item['comic_name'] as String;
                    final imageUrl = item['image_url'] as String;
                    final chapterId = item['chapter_id'] as int;
                    final chapterName = item['chapter_name'] as String;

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
                      title: Text(comicName, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('Đang đọc: $chapterName'),
                      trailing: const Icon(Icons.play_arrow_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ReaderPage(
                            chapterId: chapterId.toString(),
                            comicId: comicId,
                            comicName: comicName,
                            comicImageUrl: imageUrl,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );

    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử đọc')),
      body: content,
    );
  }
}
