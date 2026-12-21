import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:line_icons/line_icons.dart';
import 'account_page.dart';
import 'bookmark_page.dart';
import 'comic_list_page.dart';
import 'home_page.dart';

/// Thanh dieu huong GNav 4 tab giong ban goc:
/// Trang chủ | Mới cập nhật | Bookmark | Tài khoản.
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _index = 0;

  static const List<Widget> _pages = [
    HomePage(),
    ComicListPage(),
    BookmarkPage(),
    AccountPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E2027),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(17),
            topRight: Radius.circular(17),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: Offset.zero,
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            child: GNav(
              gap: 8,
              iconSize: 24,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInQuad,
              tabBackgroundColor: theme.colorScheme.primary.withValues(alpha: 0.22),
              activeColor: Colors.white,
              color: Colors.white60,
              selectedIndex: _index,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              onTabChange: (i) => setState(() => _index = i),
              tabs: const [
                GButton(icon: LineIcons.home, text: 'Trang chủ'),
                GButton(icon: LineIcons.compass, text: 'Mới cập nhật'),
                GButton(icon: LineIcons.bookmark, text: 'Bookmark'),
                GButton(icon: IconData(0xe043, fontFamily: 'MaterialIcons'), text: 'Tài khoản'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
