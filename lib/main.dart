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
      title: 'Comic Reader v1.0.1',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFF0F1115),
        cardColor: const Color(0xFF181B22),
      ),
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const MainShellPage(),
    );
  }
}
