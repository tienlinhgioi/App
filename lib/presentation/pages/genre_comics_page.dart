import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/comic_model.dart';
import '../../locator.dart';
import 'comic_detail_page.dart';

class GenreComicsPage extends StatefulWidget {
  final int genreId;
  final String genreName;

  const GenreComicsPage({
    super.key,
    required this.genreId,
    required this.genreName,
  });

  @override
  State<GenreComicsPage> createState() => _GenreComicsPageState();
}

class _GenreComicsPageState extends State<GenreComicsPage> {
  final _ds = sl<ComicRemoteDataSource>();
  final _scrollController = ScrollController();

  final List<ComicModel> _items = [];
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 300 &&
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
      final list = await _ds.getComicsByGenre(widget.genreId, page: _page);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.genreName)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _items.isEmpty
              ? Center(
                  child: FilledButton(onPressed: () => _load(reset: true), child: const Text('Thử lại')),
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
                        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                      }
                      final c = _items[i];
                      return GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ComicDetailPage(
                              comicId: c.id,
                              initialTitle: c.name,
                              initialImageUrl: c.imageUrl,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: CachedNetworkImage(
                                  imageUrl: c.imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  memCacheWidth: 300,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(c.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                            if (c.latestChapterTitle.isNotEmpty)
                              Text(
                                c.latestChapterTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
