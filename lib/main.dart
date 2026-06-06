import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/utils/logger.dart';
import 'providers/app_providers.dart';
import 'services/supabase/supabase_service.dart';
import 'services/storage_service.dart';
import 'services/notifications/notification_service.dart';
import 'shared/services/hive_cache_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env
  await dotenv.load(fileName: '.env');

  // Portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  ));

  // Initialize Supabase
  try {
    await SupabaseService.initialize();
  } catch (e) {
    appLogger.w('Supabase init failed — offline mode: $e');
  }

  // Initialize Hive offline cache
  await HiveCacheService.instance.initialize();

  // Initialize SharedPreferences flags
  final storage = StorageService();
  await storage.init();

  // Initialize local notifications
  await NotificationService.instance.initialize();

  appLogger.i('Bharat Memory Vault V${AppConfig.appVersion} — ${AppConfig.appEnv}');

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
      ],
      child: const BharatMemoryVaultApp(),
    ),
  );
}

class BharatMemoryVaultApp extends ConsumerWidget {
  const BharatMemoryVaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final isDark = ref.watch(darkModeProvider);

    return MaterialApp.router(
      title: 'Bharat Memory Vault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('hi'),
        Locale('kn'),
        Locale('ta'),
        Locale('te'),
      ],
      builder: (context, child) => _AppWrapper(child: child ?? const SizedBox()),
    );
  }
}

/// App-level wrapper: offline banner + connectivity awareness
class _AppWrapper extends ConsumerWidget {
  final Widget child;
  const _AppWrapper({required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(connectivityProvider);
    return Column(
      children: [
        Expanded(child: child),
        if (!isOnline) const _OfflineBanner(),
      ],
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        color: AppColors.warning,
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 14, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'You\'re offline — showing cached data',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
