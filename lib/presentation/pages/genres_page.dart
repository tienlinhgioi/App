import 'package:flutter/material.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/models/genre_model.dart';
import '../../locator.dart';
import 'genre_comics_page.dart';

class GenresPage extends StatefulWidget {
  const GenresPage({super.key});

  @override
  State<GenresPage> createState() => _GenresPageState();
}

class _GenresPageState extends State<GenresPage> {
  final _ds = sl<ComicRemoteDataSource>();
  List<GenreModel> _genres = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _ds.getGenres();
      if (!mounted) return;
      setState(() {
        _genres = list;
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
    return Scaffold(
      appBar: AppBar(title: const Text('Thể loại')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: FilledButton(onPressed: _load, child: const Text('Thử lại')),
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _genres
                        .map(
                          (g) => ActionChip(
                            label: Text(g.name),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => GenreComicsPage(
                                    genreId: g.id,
                                    genreName: g.name,
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                        .toList(),
                  ),
                ),
    );
  }
}
