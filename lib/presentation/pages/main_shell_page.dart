import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'account_page.dart';
import 'bookmark_page.dart';
import 'genres_page.dart';
import 'home_page.dart';

/// Thanh dieu huong GNav 4 tab dung theo ban goc: Trang chu | The loai | Bookmark | Tai khoan.
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _index = 0;

  static const List<Widget> _pages = [
    HomePage(),
    GenresPage(),
    BookmarkPage(),
    AccountPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF14171D),
          border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: GNav(
              gap: 6,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              tabBackgroundColor: primary.withValues(alpha: 0.16),
              activeColor: primary,
              color: Colors.white60,
              selectedIndex: _index,
              onTabChange: (i) => setState(() => _index = i),
              tabs: const [
                GButton(icon: Icons.home_rounded, text: 'Trang chủ'),
                GButton(icon: Icons.category_rounded, text: 'Thể loại'),
                GButton(icon: Icons.bookmark_rounded, text: 'Bookmark'),
                GButton(icon: Icons.person_rounded, text: 'Tài khoản'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
