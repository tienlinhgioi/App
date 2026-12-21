import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/datasources/comic_remote_datasource.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../data/models/comic_model.dart';
import '../../locator.dart';
import 'comic_detail_page.dart';
import 'comic_list_page.dart';
import 'genres_page.dart';
import 'notifications_page.dart';
import 'search_page.dart';

/// Trang chu theo bo cuc ban goc NetTruyen 1.1.2:
/// header Xin Chao -> Hot Release -> danh sach nut -> Truyen moi cap nhat.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _ds = sl<ComicRemoteDataSource>();
  final _userDs = sl<UserRemoteDataSource>();
  final _scrollController = ScrollController();

  static const _defaultAvatar = 'https://st.netcdn.one/avatars/default.png';

  List<ComicModel> _popular = const [];
  final List<ComicModel> _comics = [];

  String _name = 'Lữ khách';
  String _avatar = _defaultAvatar;
  String? _level;

  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _load(forceRefresh: false);
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 350 &&
          !_loadingMore &&
          _hasMore &&
          !_loading) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    if (!_userDs.isLogin) return;
    try {
      final data = await _userDs.getUserData();
      if (!mounted || data.isEmpty) return;
      setState(() {
        _name = (data['name'] ?? data['username'] ?? _name).toString();
        final avatar = (data['avatar'] ?? '').toString();
        if (avatar.isNotEmpty) _avatar = avatar;
        final level = data['level'];
        if (level != null) _level = level.toString();
      });
    } catch (_) {
      // Giu ten mac dinh neu khong lay duoc thong tin.
    }
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() {
      _loading = _comics.isEmpty;
      _error = null;
      _page = 1;
      _hasMore = true;
    });
    try {
      final results = await Future.wait([
        _ds.getPopularComics(forceRefresh: forceRefresh),
        _ds.getComics(page: 1, forceRefresh: forceRefresh),
      ]);
      if (!mounted) return;
      setState(() {
        _popular = results[0];
        _comics
          ..clear()
          ..addAll(results[1]);
        _page = 2;
        _hasMore = results[1].isNotEmpty;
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

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final more = await _ds.getComics(page: _page);
      if (!mounted) return;
      setState(() {
        _comics.addAll(more);
        _page++;
        _hasMore = more.isNotEmpty;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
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

  void _openFilter(String title, {String? gender, String? sort}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComicListPage(
          title: title,
          gender: gender,
          sort: sort,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Color(0xFF1E2027),
          statusBarIconBrightness: Brightness.light,
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _comics.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => _load(forceRefresh: true),
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _load(forceRefresh: true),
                      child: CustomScrollView(
                        controller: _scrollController,
                        slivers: [
                          SliverToBoxAdapter(child: _buildHeader()),
                          if (_popular.isNotEmpty)
                            SliverToBoxAdapter(child: _buildHotRelease()),
                          SliverToBoxAdapter(child: _buildButtonList()),
                          const SliverToBoxAdapter(child: _RecommendationHeader()),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                            sliver: SliverGrid(
                              delegate: SliverChildBuilderDelegate(
                                (context, i) => _ComicTile(
                                  comic: _comics[i],
                                  primary: primary,
                                  onTap: () => _openDetail(_comics[i]),
                                ),
                                childCount: _comics.length,
                              ),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                childAspectRatio: 0.56,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 14,
                              ),
                            ),
                          ),
                          if (_loadingMore)
                            const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                    image: DecorationImage(
                      image: NetworkImage(_avatar),
                      fit: BoxFit.cover,
                      onError: (_, __) {},
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Xin Chào,',
                        style: TextStyle(color: Color(0xFF9A9BA0), fontSize: 14),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_level != null && _level!.isNotEmpty)
                        Text(
                          'Level $_level',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white),
            tooltip: 'Thông báo',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            tooltip: 'Tìm truyện',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SearchPage()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotRelease() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: CarouselSlider.builder(
        itemCount: _popular.take(10).length,
        options: CarouselOptions(
          height: 175,
          viewportFraction: 0.45,
          enlargeCenterPage: true,
          autoPlay: true,
          autoPlayInterval: const Duration(seconds: 4),
        ),
        itemBuilder: (context, i, _) {
          final c = _popular[i];
          return GestureDetector(
            onTap: () => _openDetail(c),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: c.imageUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 420,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                        stops: [0.5, 1.0],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 8,
                    child: Text(
                      c.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildButtonList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Shortcut(
            icon: Icons.add_circle_outline,
            label: 'Thể loại',
            color: const Color(0xFF4CAF50),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GenresPage()),
            ),
          ),
          _Shortcut(
            icon: const IconData(0xf050, fontFamily: 'MaterialIcons'),
            label: 'Con gái',
            color: const Color(0xFFE91E63),
            onTap: () => _openFilter('Truyện con gái', gender: 'girl', sort: '15'),
          ),
          _Shortcut(
            icon: const IconData(0xf1ab, fontFamily: 'MaterialIcons'),
            label: 'Con trai',
            color: const Color(0xFF2196F3),
            onTap: () => _openFilter('Truyện con trai', gender: 'boy', sort: '15'),
          ),
          _Shortcut(
            icon: Icons.star,
            label: 'Xếp hạng',
            color: const Color(0xFFFFC107),
            onTap: () => _openFilter('Xếp hạng', sort: '12'),
          ),
        ],
      ),
    );
  }
}

class _RecommendationHeader extends StatelessWidget {
  const _RecommendationHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Truyện mới cập nhật',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios,
                color: Colors.white, size: 18),
            tooltip: 'Xem tất cả',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ComicListPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _Shortcut({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ComicTile extends StatelessWidget {
  final ComicModel comic;
  final Color primary;
  final VoidCallback onTap;

  const _ComicTile({
    required this.comic,
    required this.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
                    imageUrl: comic.imageUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 300,
                  ),
                  if (comic.viewCount.isNotEmpty)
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
                          '👁 ${comic.viewCount}',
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
            comic.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5),
          ),
          if (comic.latestChapterTitle.isNotEmpty)
            Text(
              comic.latestChapterTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: primary),
            ),
        ],
      ),
    );
  }
}
