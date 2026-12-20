import 'package:flutter/material.dart';
import 'core/cache/local_cache_db.dart';
import 'core/config/app_config.dart';
import 'locator.dart';
import 'presentation/pages/main_shell_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();

  // Don dep cache het han & cap nhat config o nen (khong block startup!)
  sl<LocalCacheDb>().clearExpired();
  sl<AppConfigService>().refresh();

  runApp(const ComicReaderApp());
}

class ComicReaderApp extends StatelessWidget {
  const ComicReaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NetTruyen',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      // Mau sac theo ban goc NetTruyen 1.1.2: nen toi #17181C, nhan xanh #2196F3.
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2196F3),
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF2196F3),
          onPrimary: Colors.white,
          secondary: const Color(0xFF2196F3),
          surface: const Color(0xFF1E2027),
          onSurface: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFF17181C),
        cardColor: const Color(0xFF1E2027),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E2027),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2196F3),
          brightness: Brightness.light,
        ).copyWith(
          primary: const Color(0xFF2196F3),
          onPrimary: Colors.white,
          secondary: const Color(0xFF2196F3),
        ),
      ),
      home: const MainShellPage(),
    );
  }
}
