import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/comic_model.dart';
import '../../locator.dart';
import 'comic_detail_page.dart';

/// Tab "Mới cập nhật" (tuong duong ComicPage("") cua ban goc).
/// Co the dung lai cho cac bo loc gioi tinh / xep hang tu button_list.
class ComicListPage extends StatefulWidget {
  final String title;
  final String? gender;
  final String? sort;
  final String? status;
  final String? genres;

  const ComicListPage({
    super.key,
    this.title = 'Truyện mới cập nhật',
    this.gender,
    this.sort,
    this.status,
    this.genres,
  });

  @override
  State<ComicListPage> createState() => _ComicListPageState();
}

class _ComicListPageState extends State<ComicListPage> {
  final _ds = sl<ComicRemoteDataSource>();
  final _scrollController = ScrollController();

  final List<ComicModel> _items = [];
  String? _sort;
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  static const _sortOptions = [
    ('Mới cập nhật', ''),
    ('Top ngày', 'day'),
    ('Top tuần', 'week'),
    ('Top tháng', 'month'),
  ];

  bool get _hasFilter => widget.gender != null ||
      widget.status != null ||
      widget.genres != null ||
      (widget.sort ?? _sort) != null;

  @override
  void initState() {
    super.initState();
    _sort = widget.sort;
    _load(reset: true);
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 300 &&
          !_loadingMore &&
          _hasMore &&
          !_loading) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<List<ComicModel>> _fetch() async {
    if (_hasFilter) {
      try {
        return await _ds.getComicsAdvanced(
          page: _page,
          gender: widget.gender,
          sort: _sort,
          status: widget.status,
          genres: widget.genres,
        );
      } catch (_) {
        // API loc nang cao khong san: van hien danh sach thuong.
      }
    }
    return _ds.getComics(page: _page);
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _hasMore = true;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final list = await _fetch();
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(list);
        _hasMore = list.isNotEmpty;
        _page++;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  void _changeSort(String value) {
    if (_sort == value || (value.isEmpty && _sort == null)) return;
    setState(() => _sort = value.isEmpty ? null : value);
    _load(reset: true);
  }

  void _openDetail(ComicModel comic) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComicDetailPage(
          comicId: comic.id,
          initialTitle: comic.name,
          initialImageUrl: comic.imageUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 6, 6),
              child: Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: _sortOptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final (label, value) = _sortOptions[i];
                  final selected = (_sort ?? '') == value;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => _changeSort(value),
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
                    backgroundColor: const Color(0xFF1E2027),
                    labelStyle: TextStyle(color: selected ? Colors.white : Colors.white70),
                    side: BorderSide.none,
                  );
                },
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: () => _load(reset: true),
                                child: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _load(reset: true),
                          child: GridView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(14),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 0.56,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 14,
                            ),
                            itemCount: _items.length + (_loadingMore ? 3 : 0),
                            itemBuilder: (context, i) {
                              if (i >= _items.length) {
                                return const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                );
                              }
                              final c = _items[i];
                              return GestureDetector(
                                onTap: () => _openDetail(c),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            CachedNetworkImage(
                                              imageUrl: c.imageUrl,
                                              fit: BoxFit.cover,
                                              memCacheWidth: 300,
                                            ),
                                            if (c.viewCount.isNotEmpty)
                                              Positioned(
                                                left: 0,
                                                right: 0,
                                                bottom: 0,
                                                child: Container(
                                                  color: Colors.black54,
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 2,
                                                  ),
                                                  child: Text(
                                                    '👁 ${c.viewCount}',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      c.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    if (c.latestChapterTitle.isNotEmpty)
                                      Text(
                                        c.latestChapterTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Theme.of(context).colorScheme.primary,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
