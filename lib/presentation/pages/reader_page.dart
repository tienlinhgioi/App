import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/cache/local_cache_db.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../data/models/chapter_model.dart';
import '../../locator.dart';
import 'comment_page.dart';

/// Man hinh doc truyen toi uu:
/// - ListView.builder + cacheExtent vua phai de cuon muot
/// - Gioi han memCacheWidth theo chieu rong man hinh (tranh tran RAM)
/// - Preload truoc 2 anh tiep theo
/// - Tu dong luu lich su local + goi /history/update de server cong exp/linh thach
/// - Cuon den cuoi chapter => tu dong sang chapter ke tiep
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
  final ComicRemoteDataSource _ds = sl<ComicRemoteDataSource>();
  final UserRemoteDataSource _userDs = sl<UserRemoteDataSource>();
  final LocalCacheDb _cacheDb = sl<LocalCacheDb>();
  final ScrollController _scrollController = ScrollController();

  late String _currentChapterId;
  ChapterContentModel? _chapter;
  bool _loading = true;
  bool _showBars = true;
  bool _autoAdvancing = false;
  String? _error;
  int _loadToken = 0;

  /// Tranh goi /history/update trung lap cho cung 1 chapter trong 1 phien doc.
  final Set<String> _reportedChapters = <String>{};

  /// Da tu dong chuyen chapter nay roi (tranh lap vo han o cuoi trang).
  final Set<String> _autoAdvancedChapters = <String>{};

  @override
  void initState() {
    super.initState();
    _currentChapterId = widget.chapterId;
    _scrollController.addListener(_onScroll);
    _loadChapter(_currentChapterId);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _loading || _autoAdvancing) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;
    if (position.pixels < position.maxScrollExtent - 240) return;

    final chapter = _chapter;
    if (chapter == null || !chapter.hasNext) return;
    if (_autoAdvancedChapters.contains(_currentChapterId)) return;

    _autoAdvancedChapters.add(_currentChapterId);
    _autoAdvancing = true;
    _loadChapter(chapter.nextId);
  }

  Future<void> _loadChapter(String id) async {
    final token = ++_loadToken;
    setState(() {
      _loading = true;
      _error = null;
      _currentChapterId = id;
    });

    try {
      final data = await _ds.getChapter(id);
      if (!mounted || token != _loadToken) return;

      setState(() {
        _chapter = data;
        _loading = false;
        _autoAdvancing = false;
      });
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }

      final comicId = data.comicId != 0 ? data.comicId : widget.comicId;
      final chapterId = int.tryParse(id) ?? 0;

      // 1) Lich su local: luu tuc thi de doc tiep khong can mang.
      await _cacheDb.upsertLocalHistory(
        comicId: comicId,
        comicName: data.comicName.isNotEmpty ? data.comicName : widget.comicName,
        imageUrl: widget.comicImageUrl,
        chapterId: chapterId,
        chapterName: data.name,
      );

      // 2) Quan trong: goi server de nhan exp/linh thach (best-effort, khong chan UI).
      //    Day cung la luong chay khi tu dong sang chapter ke tiep.
      if (chapterId > 0 && !_reportedChapters.contains(id) && _userDs.isLogin) {
        _reportedChapters.add(id);
        unawaited(
          _userDs.updateHistory(comicId: comicId, chapterId: chapterId).catchError((_) => false),
        );
      }

      // 3) Prefetch chapter ke tiep o nen.
      if (data.hasNext) {
        _ds.getChapter(data.nextId).ignore();
      }
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _chapter = null;
        _error = e.toString();
        _loading = false;
        _autoAdvancing = false;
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
                          comicId: chapter != null && chapter.comicId != 0 ? chapter.comicId : widget.comicId,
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
                    itemCount: chapter.imageUrls.length + (chapter.hasNext ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == chapter.imageUrls.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: ElevatedButton.icon(
                              onPressed: () => _loadChapter(chapter.nextId),
                              icon: const Icon(Icons.chevron_right),
                              label: const Text('Đọc chương tiếp theo'),
                            ),
                          ),
                        );
                      }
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
                    const Text('Tự động sang chương sau', style: TextStyle(fontSize: 11, color: Colors.white54)),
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
