import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/cache/local_cache_db.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/chapter_model.dart';
import '../../locator.dart';
import 'comment_page.dart';

/// Man hinh doc truyen toi uu:
/// - ListView.builder + cacheExtent vua phai de cuon muot
/// - Gioi han memCacheWidth theo chieu rong man hinh (tranh tran RAM)
/// - Preload truoc 2 anh tiep theo
/// - Tu dong luu lich su doc vao SQLite
class ReaderPage extends StatefulWidget {
  final String chapterId;
  final int comicId;
  final String comicName;
  final String comicImageUrl;

  const ReaderPage({
    super.key,
    required this.chapterId,
    required this.comicId,
    required this.comicName,
    required this.comicImageUrl,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  final _ds = sl<ComicRemoteDataSource>();
  final _cacheDb = sl<LocalCacheDb>();
  final _scrollController = ScrollController();

  late String _currentChapterId;
  ChapterContentModel? _chapter;
  bool _loading = true;
  bool _showBars = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _currentChapterId = widget.chapterId;
    _loadChapter(_currentChapterId);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadChapter(String id) async {
    setState(() {
      _loading = true;
      _error = null;
      _currentChapterId = id;
    });
    try {
      final data = await _ds.getChapter(id);
      if (!mounted) return;
      setState(() {
        _chapter = data;
        _loading = false;
      });
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      // Luu lich su doc local tuc thi
      await _cacheDb.upsertLocalHistory(
        comicId: data.comicId != 0 ? data.comicId : widget.comicId,
        comicName: data.comicName.isNotEmpty ? data.comicName : widget.comicName,
        imageUrl: widget.comicImageUrl,
        chapterId: int.tryParse(id) ?? 0,
        chapterName: data.name,
      );
      // Prefetch chapter ke tiep o nen (khong block UI)
      if (data.hasNext) {
        _ds.getChapter(data.nextId).ignore();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _toggleBars() {
    setState(() => _showBars = !_showBars);
    SystemChrome.setEnabledSystemUIMode(
      _showBars ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
    );
  }

  void _preloadAround(int index, List<String> urls) {
    for (int i = index + 1; i <= index + 2 && i < urls.length; i++) {
      precacheImage(CachedNetworkImageProvider(urls[i]), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chapter = _chapter;
    final memCacheWidth = (MediaQuery.of(context).size.width * MediaQuery.of(context).devicePixelRatio).round();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _showBars
          ? AppBar(
              title: Text(chapter?.name ?? 'Đang tải...', maxLines: 1, overflow: TextOverflow.ellipsis),
              backgroundColor: Colors.black87,
              actions: [
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline),
                  tooltip: 'Bình luận chương',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CommentPage(
                          comicId: chapter?.comicId != 0 && chapter != null ? chapter.comicId : widget.comicId,
                          chapterId: int.tryParse(_currentChapterId) ?? 0,
                          title: 'Bình luận ${chapter?.name ?? ''}',
                        ),
                      ),
                    );
                  },
                ),
              ],
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || chapter == null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error ?? 'Không tải được chương'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => _loadChapter(_currentChapterId),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : GestureDetector(
                  onTap: _toggleBars,
                  child: ListView.builder(
                    controller: _scrollController,
                    cacheExtent: 1200,
                    itemCount: chapter.imageUrls.length,
                    itemBuilder: (context, i) {
                      _preloadAround(i, chapter.imageUrls);
                      return CachedNetworkImage(
                        imageUrl: chapter.imageUrls[i],
                        fit: BoxFit.fitWidth,
                        memCacheWidth: memCacheWidth,
                        placeholder: (_, __) => const SizedBox(
                          height: 280,
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (_, __, ___) => const SizedBox(
                          height: 180,
                          child: Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54)),
                        ),
                      );
                    },
                  ),
                ),
      bottomNavigationBar: (_showBars && chapter != null)
          ? SafeArea(
              child: Container(
                color: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: chapter.hasPrev ? () => _loadChapter(chapter.prevId) : null,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Chương trước'),
                    ),
                    TextButton.icon(
                      onPressed: chapter.hasNext ? () => _loadChapter(chapter.nextId) : null,
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Chương sau'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
