import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/logger.dart';

/// Singleton wrapper around the Supabase client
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

  /// Returns the currently authenticated user, or null
  static User? get currentUser => auth.currentUser;

  /// Returns the current session
  static Session? get currentSession => auth.currentSession;

  /// True if a user is logged in
  static bool get isAuthenticated => currentUser != null;

  /// Current user ID shorthand
  static String get userId => currentUser?.id ?? '';
}
