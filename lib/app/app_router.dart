import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_shell.dart';
import 'app_flavor.dart';
import '../features/admin/admin_accounts_screen.dart';
import '../features/admin/admin_activity_screen.dart';
import '../features/admin/admin_broadcast_screen.dart';
import '../features/admin/admin_leaves_screen.dart';
import '../features/admin/admin_live_map_screen.dart';
import '../features/admin/admin_ops_more_screens.dart';
import '../features/admin/admin_panel_screen.dart';
import '../features/admin/admin_reports_screen.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/help/help_terms_screen.dart';
import '../features/hire/hire_requests_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tickets/tickets_screen.dart';
import '../features/worker/worker_leaves_screen.dart';

class AppRouter {
  AppRouter({required AuthController authController}) : _auth = authController;

  final AuthController _auth;

  late final GoRouter router = GoRouter(
    initialLocation: AppFlavorConfig.defaultHomeRoute,
    refreshListenable: _auth,
    redirect: _redirect,
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
          GoRoute(path: '/tickets', builder: (context, state) => const TicketsScreen()),
          GoRoute(path: '/hire-worker', builder: (context, state) => const HireRequestsScreen()),
          GoRoute(path: '/worker-leaves', builder: (context, state) => const WorkerLeavesScreen()),
          GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
          GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
          GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
          GoRoute(path: '/help', builder: (context, state) => const HelpTermsScreen()),
          GoRoute(path: '/admin-panel', builder: (context, state) => const AdminPanelScreen()),
          GoRoute(path: '/admin-live-map', builder: (context, state) => const AdminLiveMapScreen()),
          GoRoute(path: '/admin-ops', builder: (context, state) => const AdminOpsScreen()),
          GoRoute(path: '/admin-more', builder: (context, state) => const AdminMoreScreen()),
          GoRoute(path: '/admin-leaves', builder: (context, state) => const AdminLeavesScreen()),
          GoRoute(path: '/admin-reports', builder: (context, state) => const AdminReportsScreen()),
          GoRoute(
            path: '/admin-panel/users',
            builder: (context, state) => const AdminAccountsScreen(managedRole: 'user'),
          ),
          GoRoute(
            path: '/admin-panel/workers',
            builder: (context, state) => const AdminAccountsScreen(managedRole: 'worker'),
          ),
          GoRoute(path: '/admin-activity', builder: (context, state) => const AdminActivityScreen()),
          GoRoute(path: '/broadcast-desk', builder: (context, state) => const AdminBroadcastScreen()),
        ],
      ),
    ],
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    const publicRoutes = {'/login', '/signup', '/forgot-password'};
    const adminRoutes = {
      '/admin-panel',
      '/admin-live-map',
      '/admin-ops',
      '/admin-more',
      '/admin-leaves',
      '/admin-reports',
      '/admin-panel/users',
      '/admin-panel/workers',
      '/admin-activity',
      '/broadcast-desk',
    };

    if (!_auth.isAuthenticated) {
      if (location == '/login') return null;
      if (AppFlavorConfig.isCitizen && (location == '/signup' || location == '/forgot-password')) {
        return null;
      }
      return '/login';
    }

    final role = _auth.currentUser?.role;
    final defaultHome = AppFlavorConfig.isAdmin || role == 'admin' ? '/admin-panel' : '/dashboard';

    if (publicRoutes.contains(location)) {
      return AppFlavorConfig.isCitizen && _auth.needsContactDetails() ? '/profile' : defaultHome;
    }

    if (AppFlavorConfig.isCitizen && _auth.needsContactDetails()) {
      return location == '/profile' ? null : '/profile';
    }

    if ((AppFlavorConfig.isAdmin || role == 'admin') && location == '/dashboard') {
      return '/admin-panel';
    }

    if ((!AppFlavorConfig.isAdmin || role != 'admin') && adminRoutes.contains(location)) {
      return '/dashboard';
    }

    if ((!AppFlavorConfig.isWorker || role != 'worker') && location == '/worker-leaves') {
      return defaultHome;
    }

    return null;
  }
}
