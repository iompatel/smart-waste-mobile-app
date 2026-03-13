import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_shell.dart';
import '../features/admin/admin_accounts_screen.dart';
import '../features/admin/admin_activity_screen.dart';
import '../features/admin/admin_broadcast_screen.dart';
import '../features/admin/admin_create_account_screen.dart';
import '../features/admin/admin_panel_screen.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/signup_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/hire/hire_requests_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tickets/tickets_screen.dart';

class AppRouter {
  AppRouter({required AuthController authController})
    : router = GoRouter(
        initialLocation: '/login',
        refreshListenable: authController,
        redirect: (context, state) {
          final isAuthed = authController.isAuthenticated;
          final location = state.matchedLocation;
          final isAuthRoute = location == '/login' || location == '/signup' || location == '/forgot-password';
          final user = authController.currentUser;
          final profileIncomplete = authController.needsContactDetails(user);
          final isProfileRoute = location == '/profile';

          if (!isAuthed && !isAuthRoute) {
            return '/login';
          }

          if (isAuthed && profileIncomplete && !isProfileRoute) {
            return '/profile';
          }

          if (isAuthed && isAuthRoute) {
            if (profileIncomplete) {
              return '/profile';
            }
            return authController.currentUser?.role == 'admin' ? '/admin-panel' : '/dashboard';
          }

          final isAdminRoute = location.startsWith('/admin') || location.startsWith('/broadcast-desk');
          if (isAdminRoute && authController.currentUser?.role != 'admin') {
            return '/dashboard';
          }

          if (isAuthed && authController.currentUser?.role == 'admin' && location == '/dashboard') {
            return '/admin-panel';
          }

          return null;
        },
        routes: [
          GoRoute(
            path: '/login',
            builder: (context, state) => const LoginScreen(),
          ),
          GoRoute(
            path: '/signup',
            builder: (context, state) => const SignupScreen(),
          ),
          GoRoute(
            path: '/forgot-password',
            builder: (context, state) => const ForgotPasswordScreen(),
          ),
          ShellRoute(
            builder: (context, state, child) => AppShell(child: child),
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
              GoRoute(
                path: '/tickets',
                builder: (context, state) => const TicketsScreen(),
              ),
              GoRoute(
                path: '/hire-worker',
                builder: (context, state) => const HireRequestsScreen(),
              ),
              GoRoute(
                path: '/notifications',
                builder: (context, state) => const NotificationsScreen(),
              ),
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
              GoRoute(
                path: '/admin-panel',
                builder: (context, state) => const AdminPanelScreen(),
              ),
              GoRoute(
                path: '/admin-panel/users',
                builder: (context, state) => const AdminAccountsScreen(managedRole: 'user'),
              ),
              GoRoute(
                path: '/admin-panel/users/new',
                builder: (context, state) => const AdminCreateAccountScreen(managedRole: 'user'),
              ),
              GoRoute(
                path: '/admin-panel/workers',
                builder: (context, state) => const AdminAccountsScreen(managedRole: 'worker'),
              ),
              GoRoute(
                path: '/admin-panel/workers/new',
                builder: (context, state) => const AdminCreateAccountScreen(managedRole: 'worker'),
              ),
              GoRoute(
                path: '/admin-activity',
                builder: (context, state) => const AdminActivityScreen(),
              ),
              GoRoute(
                path: '/broadcast-desk',
                builder: (context, state) => const AdminBroadcastScreen(),
              ),
            ],
          ),
        ],
        errorBuilder: (context, state) => Scaffold(
          body: Center(
            child: Text(
              state.error?.toString() ?? 'Unknown navigation error.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

  final GoRouter router;
}
