import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/errors/failure.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/comic_model.dart';
import '../../locator.dart';
import 'comic_detail_page.dart';

/// Tim kiem toi uu: Debounce 350ms + CancelToken de huy request cu khi go nhanh.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _ds = sl<ComicRemoteDataSource>();
  final _controller = TextEditingController();
  Timer? _debounce;
  CancelToken? _cancelToken;

  List<ComicModel> _results = const [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    final q = text.trim();
    if (q.isEmpty) {
      _cancelToken?.cancel();
      setState(() {
        _results = const [];
        _loading = false;
        _error = null;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    _cancelToken?.cancel();
    _cancelToken = CancelToken();

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _ds.searchComics(q, cancelToken: _cancelToken);
      if (!mounted) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } on CancelledFailure {
      // Bo qua request da bi huy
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
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          onChanged: _onChanged,
          decoration: const InputDecoration(
            hintText: 'Tìm tên truyện...',
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _results.isEmpty
                  ? const Center(child: Text('Nhập từ khóa để tìm truyện'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _results.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final c = _results[i];
                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: c.imageUrl,
                              width: 48,
                              height: 68,
                              fit: BoxFit.cover,
                              memCacheWidth: 160,
                            ),
                          ),
                          title: Text(c.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: c.latestChapterTitle.isNotEmpty ? Text(c.latestChapterTitle) : null,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ComicDetailPage(
                                comicId: c.id,
                                initialTitle: c.name,
                                initialImageUrl: c.imageUrl,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
