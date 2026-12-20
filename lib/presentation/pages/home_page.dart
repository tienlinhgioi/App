import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/comic_model.dart';
import '../../locator.dart';
import 'comic_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _ds = sl<ComicRemoteDataSource>();
  List<ComicModel> _popular = const [];
  List<ComicModel> _comics = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = _comics.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _ds.getPopularComics(forceRefresh: forceRefresh),
        _ds.getComics(page: 1, forceRefresh: forceRefresh),
      ]);
      if (!mounted) return;
      setState(() {
        _popular = results[0];
        _comics = results[1];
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
      appBar: AppBar(
        title: const Text('Comic Reader v1.0.2'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _comics.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: () => _load(forceRefresh: true), child: const Text('Thử lại')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _load(forceRefresh: true),
                  child: CustomScrollView(
                    slivers: [
                      if (_popular.isNotEmpty) ...[
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Text('Nổi bật', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 210,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _popular.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (context, i) {
                                final c = _popular[i];
                                return GestureDetector(
                                  onTap: () => _openDetail(c),
                                  child: SizedBox(
                                    width: 125,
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
                                              memCacheWidth: 320,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          c.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 20, 16, 10),
                          child: Text('Mới cập nhật', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final c = _comics[i];
                              return GestureDetector(
                                onTap: () => _openDetail(c),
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
                            childCount: _comics.length,
                          ),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.56,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
