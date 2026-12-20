import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/auth/google_auth.dart';
import 'core/cache/local_cache_db.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'data/datasources/comic_remote_datasource.dart';
import 'data/datasources/user_remote_datasource.dart';

final sl = GetIt.instance;

Future<void> setupLocator() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  final apiClient = ApiClient(prefs: prefs);
  sl.registerSingleton<ApiClient>(apiClient);

  final configService = AppConfigService(dio: apiClient.dio, prefs: prefs);
  configService.loadCached();
  sl.registerSingleton<AppConfigService>(configService);

  final cacheDb = LocalCacheDb();
  sl.registerSingleton<LocalCacheDb>(cacheDb);

  sl.registerLazySingleton<ComicRemoteDataSource>(
    () => ComicRemoteDataSource(
      apiClient: sl(),
      configService: sl(),
      cacheDb: sl(),
    ),
  );

  sl.registerLazySingleton<UserRemoteDataSource>(
    () => UserRemoteDataSource(
      apiClient: sl(),
      configService: sl(),
      cacheDb: sl(),
    ),
  );

  sl.registerLazySingleton<GoogleAuthService>(() => GoogleAuthService());
}
