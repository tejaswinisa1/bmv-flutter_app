import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/app_providers.dart';
import '../../screens/splash_screen.dart';
import '../../screens/onboarding_screen.dart';
import '../../screens/auth_screen.dart';
import '../../screens/family_setup_screen.dart';
import '../../screens/main_shell.dart';
import '../../screens/document_detail_screen.dart';
import '../../screens/upload_screen.dart';
import '../../screens/review_extraction_screen.dart';
import '../../screens/reminders_screen.dart';
import '../../screens/emergency_vault_screen.dart';
import '../../screens/family_insights_screen.dart';
import '../../screens/timeline_screen.dart';
import '../../screens/notifications_screen.dart';
import '../../screens/settings_screen.dart';
// V5 screens
import '../../screens/pricing_screen.dart';
import '../../screens/privacy_center_screen.dart';
import '../../screens/referral_screen.dart';
import '../../screens/admin_dashboard_screen.dart';
import '../../screens/audit_log_screen.dart';

// Pending file for upload→review handoff
File? _pendingFile;
String _pendingSource = 'gallery';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppConstants.routeSplash,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final auth   = ref.read(authProvider);
      final loc    = state.matchedLocation;
      const public = {
        AppConstants.routeSplash, AppConstants.routeOnboarding,
        AppConstants.routeAuth,   AppConstants.routeFamilySetup,
      };
      if (!auth.isLoggedIn && !public.contains(loc)) return AppConstants.routeAuth;
      return null;
    },
    routes: [
      // ── Pre-auth ────────────────────────────────────────────────────
      GoRoute(
        path: AppConstants.routeSplash,
        pageBuilder: (ctx, state) => _fade(state,
            SplashScreen(onComplete: () => _afterSplash(ctx, ref))),
      ),
      GoRoute(
        path: AppConstants.routeOnboarding,
        pageBuilder: (ctx, state) => _slide(state,
            OnboardingScreen(onComplete: () async {
              await ref.read(storageServiceProvider).setOnboardingComplete();
              ctx.go(AppConstants.routeAuth);
            })),
      ),
      GoRoute(
        path: AppConstants.routeAuth,
        pageBuilder: (ctx, state) => _fade(state,
            AuthScreen(onSuccess: () {
              ctx.go(ref.read(storageServiceProvider).isFamilySetupComplete
                  ? AppConstants.routeHome
                  : AppConstants.routeFamilySetup);
            })),
      ),
      GoRoute(
        path: AppConstants.routeFamilySetup,
        pageBuilder: (ctx, state) => _slide(state,
            FamilySetupScreen(onComplete: () => ctx.go(AppConstants.routeHome))),
      ),

      // ── Main shell ──────────────────────────────────────────────────
      GoRoute(
        path: AppConstants.routeHome,
        pageBuilder: (ctx, state) => _fade(state,
            MainShell(onLogout: () => ctx.go(AppConstants.routeAuth))),
      ),

      // ── Document flows ───────────────────────────────────────────────
      GoRoute(
        path: AppConstants.routeUpload,
        pageBuilder: (ctx, state) => _slide(state,
            UploadScreen(onFileSelected: (file, source) {
              _pendingFile   = file;
              _pendingSource = source;
              ctx.push(AppConstants.routeReview);
            })),
      ),
      GoRoute(
        path: AppConstants.routeReview,
        pageBuilder: (ctx, state) {
          final file = _pendingFile;
          if (file == null) return _fade(state, const Scaffold(body: Center(child: Text('No file'))));
          return _slide(state, ReviewExtractionScreen(
            file: file, source: _pendingSource,
            onSaved: () { _pendingFile = null; ctx.go(AppConstants.routeHome); },
          ));
        },
      ),
      GoRoute(
        path: '/document/:id',
        pageBuilder: (ctx, state) => _slide(state,
            DocumentDetailScreen(
              documentId: state.pathParameters['id'] ?? '',
              onAskAI: () => ctx.go(AppConstants.routeAssistant),
            )),
      ),

      // ── Overlay screens ──────────────────────────────────────────────
      GoRoute(path: AppConstants.routeReminders,     pageBuilder: (ctx, state) => _slide(state, const RemindersScreen())),
      GoRoute(path: AppConstants.routeEmergency,     pageBuilder: (ctx, state) => _slide(state, EmergencyVaultScreen(onDocumentTap: (id) => ctx.push('/document/$id')))),
      GoRoute(path: AppConstants.routeInsights,      pageBuilder: (ctx, state) => _slide(state, const FamilyInsightsScreen())),
      GoRoute(path: AppConstants.routeTimeline,      pageBuilder: (ctx, state) => _slide(state, TimelineScreen(onDocumentTap: (id) => ctx.push('/document/$id')))),
      GoRoute(path: AppConstants.routeNotifications, pageBuilder: (ctx, state) => _slide(state, const NotificationsScreen())),
      GoRoute(path: AppConstants.routeSettings,      pageBuilder: (ctx, state) => _slide(state, SettingsScreen(
        onLogout:   () => ctx.go(AppConstants.routeAuth),
        onTimeline: () => ctx.push(AppConstants.routeTimeline),
        onInsights: () => ctx.push(AppConstants.routeInsights),
        onEmergency:() => ctx.push(AppConstants.routeEmergency),
      ))),

      // ── V5 screens ───────────────────────────────────────────────────
      GoRoute(path: AppConstants.routePricing,  pageBuilder: (ctx, state) => _slide(state, const PricingScreen())),
      GoRoute(path: AppConstants.routePrivacy,  pageBuilder: (ctx, state) => _slide(state, const PrivacyCenterScreen())),
      GoRoute(path: AppConstants.routeReferral, pageBuilder: (ctx, state) => _slide(state, const ReferralScreen())),
      GoRoute(path: AppConstants.routeAdmin,    pageBuilder: (ctx, state) => _slide(state, const AdminDashboardScreen())),
      GoRoute(path: AppConstants.routeAuditLog, pageBuilder: (ctx, state) => _slide(state, const AuditLogScreen())),

      // Tab aliases — redirect to home (shell handles tab state internally)
      GoRoute(path: AppConstants.routeVault,     redirect: (_, __) => AppConstants.routeHome),
      GoRoute(path: AppConstants.routeActions,   redirect: (_, __) => AppConstants.routeHome),
      GoRoute(path: AppConstants.routeAssistant, redirect: (_, __) => AppConstants.routeHome),
    ],
    errorBuilder: (ctx, state) => Scaffold(
      body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('🗺️', style: TextStyle(fontSize: 48)),
        const SizedBox(height: 16),
        Text('Page not found: ${state.uri}'),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: () => ctx.go(AppConstants.routeHome), child: const Text('Go Home')),
      ])),
    ),
  );
});

void _afterSplash(BuildContext ctx, Ref ref) {
  final storage = ref.read(storageServiceProvider);
  if (!storage.isOnboardingComplete) {
    ctx.go(AppConstants.routeOnboarding);
  } else if (!ref.read(authProvider).isLoggedIn && storage.authUser == null) {
    ctx.go(AppConstants.routeAuth);
  } else if (!storage.isFamilySetupComplete) {
    ctx.go(AppConstants.routeFamilySetup);
  } else {
    ctx.go(AppConstants.routeHome);
  }
}

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey, child: child,
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 280),
    );

CustomTransitionPage<void> _slide(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey, child: child,
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 260),
    );
