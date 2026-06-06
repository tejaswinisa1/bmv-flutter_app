import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/logger.dart';
class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();
  static SupabaseClient get client => Supabase.instance.client;
  static GoTrueClient get auth => Supabase.instance.client.auth;
  static SupabaseStorageClient get storage =>
      Supabase.instance.client.storage;
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
      debug: AppConfig.isDevelopment,
    );
    appLogger.i('Supabase initialized: ${AppConfig.supabaseUrl}');
  }
  static User? get currentUser => auth.currentUser;
  static Session? get currentSession => auth.currentSession;
  static bool get isAuthenticated => currentUser != null;
  static String get userId => currentUser?.id ?? '';
}
