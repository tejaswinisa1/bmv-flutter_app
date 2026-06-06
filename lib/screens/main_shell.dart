import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../providers/app_providers.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'vault_screen.dart';
import 'action_center_screen.dart';
import 'ai_assistant_screen.dart';
import 'settings_screen.dart';

/// MainShell — bottom nav with 5 tabs.
/// Uses internal state for tab switching; go_router handles full-screen pushes.
class MainShell extends ConsumerStatefulWidget {
  final VoidCallback onLogout;

  const MainShell({super.key, required this.onLogout});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _tab = 0;

  void _goTab(int index) {
    if (_tab == index) return;
    setState(() => _tab = index);
  }

  Widget _buildBody() => switch (_tab) {
        0 => DashboardScreen(
            onNavigate: _goTab,
            onUpload: () => context.push(AppConstants.routeUpload),
            onDocumentTap: (id) => context.push('/document/$id'),
            onNotifications: () =>
                context.push(AppConstants.routeNotifications),
            onEmergency: () => context.push(AppConstants.routeEmergency),
            onInsights: () => context.push(AppConstants.routeInsights),
            onTimeline: () => context.push(AppConstants.routeTimeline),
          ),
        1 => VaultScreen(
            onDocumentTap: (id) => context.push('/document/$id'),
            onUpload: () => context.push(AppConstants.routeUpload),
          ),
        2 => const ActionCenterScreen(),
        3 => const AIAssistantScreen(),
        4 => SettingsScreen(
            onLogout: widget.onLogout,
            onTimeline: () => context.push(AppConstants.routeTimeline),
            onInsights: () => context.push(AppConstants.routeInsights),
            onEmergency: () => context.push(AppConstants.routeEmergency),
          ),
        _ => const SizedBox.shrink(),
      };

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: _buildBody(),
        ),
      ),
      bottomNavigationBar: _BottomNav(
        selectedIndex: _tab,
        unreadCount: unread,
        onTab: _goTab,
        onAdd: () => context.push(AppConstants.routeUpload),
      ),
    );
  }
}

// ── Bottom Nav ────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final int unreadCount;
  final void Function(int) onTab;
  final VoidCallback onAdd;

  const _BottomNav({
    required this.selectedIndex,
    required this.unreadCount,
    required this.onTab,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        border: Border(
          top: BorderSide(
            color: isDark
                ? AppColors.darkDivider
                : AppColors.divider,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
                selected: selectedIndex == 0,
                onTap: () => onTab(0),
              ),
              _NavItem(
                icon: Icons.folder_outlined,
                activeIcon: Icons.folder_rounded,
                label: 'Vault',
                selected: selectedIndex == 1,
                onTap: () => onTab(1),
              ),
              // Centre FAB
              Expanded(
                child: GestureDetector(
                  onTap: onAdd,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primaryDark
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppColors.primary.withValues(alpha: 0.38),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: Colors.white, size: 28),
                      ),
                    ],
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.bolt_outlined,
                activeIcon: Icons.bolt_rounded,
                label: 'Actions',
                selected: selectedIndex == 2,
                onTap: () => onTab(2),
              ),
              _NavItem(
                icon: Icons.smart_toy_outlined,
                activeIcon: Icons.smart_toy_rounded,
                label: 'AI',
                selected: selectedIndex == 3,
                onTap: () => onTab(3),
              ),
              _NavItem(
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'More',
                selected: selectedIndex == 4,
                onTap: () => onTab(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon, activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const activeColor   = AppColors.primary;
    final inactiveColor =
        isDark ? AppColors.darkTextTertiary : AppColors.textTertiary;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(
                selected ? activeIcon : icon,
                key: ValueKey(selected),
                size: 24,
                color: selected ? activeColor : inactiveColor,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? activeColor : inactiveColor,
                letterSpacing: selected ? 0.2 : 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
