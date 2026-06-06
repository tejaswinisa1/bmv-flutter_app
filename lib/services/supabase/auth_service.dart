import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/utils/logger.dart';
import 'supabase_service.dart';

/// Handles all authentication operations via Supabase Auth
class AuthService {
  final _auth = SupabaseService.auth;
  final _client = SupabaseService.client;

  // ── Sign Up ──────────────────────────────────────────────────────────────────
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await _auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName},
      );
      if (response.user != null) {
        // Upsert user profile
        await _client.from(AppConfig.tableUsers).upsert({
          'id': response.user!.id,
          'full_name': fullName,
          'email': email,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      appLogger.i('User signed up: ${response.user?.email}');
      return response;
    } on AuthException catch (e) {
      appLogger.e('Sign up failed', error: e);
      throw AuthError(e.message);
    }
  }

  // ── Sign In ──────────────────────────────────────────────────────────────────
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      appLogger.i('User signed in: ${response.user?.email}');
      return response;
    } on AuthException catch (e) {
      appLogger.e('Sign in failed', error: e);
      throw AuthError(e.message);
    }
  }

  // ── Forgot Password ───────────────────────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.resetPasswordForEmail(email);
      appLogger.i('Password reset email sent to $email');
    } on AuthException catch (e) {
      throw AuthError(e.message);
    }
  }

  // ── Sign Out ──────────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
    appLogger.i('User signed out');
  }

  // ── Session / User ────────────────────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => currentUser != null;

  /// Stream of auth state changes
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  // ── Get / Update User Profile ─────────────────────────────────────────────────
  Future<Map<String, dynamic>?> getUserProfile() async {
    if (!isAuthenticated) return null;
    try {
      final data = await _client
          .from(AppConfig.tableUsers)
          .select()
          .eq('id', SupabaseService.userId)
          .maybeSingle();
      return data;
    } catch (e) {
      appLogger.w('Could not load user profile: $e');
      return null;
    }
  }

  Future<void> updateUserProfile({
    String? fullName,
    String? phone,
    String? preferredLanguage,
  }) async {
    if (!isAuthenticated) return;
    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (fullName != null) updates['full_name'] = fullName;
    if (phone != null) updates['phone'] = phone;
    if (preferredLanguage != null) {
      updates['preferred_language'] = preferredLanguage;
    }
    await _client
        .from(AppConfig.tableUsers)
        .update(updates)
        .eq('id', SupabaseService.userId);
  }

  // ── Delete Account ────────────────────────────────────────────────────────────
  /// Deletes all user data and account. Irreversible.
  Future<void> deleteAccount() async {
    if (!isAuthenticated) return;
    final uid = SupabaseService.userId;
    try {
      // Delete all user data (cascades via RLS/FK)
      await _client
          .from(AppConfig.tableDocuments)
          .delete()
          .eq('uploaded_by', uid);
      await _client
          .from(AppConfig.tableFamilies)
          .delete()
          .eq('owner_id', uid);
      await _client
          .from(AppConfig.tableUsers)
          .delete()
          .eq('id', uid);
      await signOut();
      appLogger.i('Account deleted for user: $uid');
    } catch (e) {
      throw StorageError('Failed to delete account: $e');
    }
  }
}
