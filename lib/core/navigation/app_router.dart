import 'package:due_day/core/navigation/go_router_refresh_stream.dart';
// Navigation Shell
import 'package:due_day/core/navigation/main_wrapper_page.dart';
import 'package:due_day/features/accounts/presentation/pages/accounts_page.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/auth/presentation/pages/login_page.dart';
import 'package:due_day/features/auth/presentation/pages/signup_page.dart';
import 'package:due_day/features/categories/presentation/pages/categories_page.dart';
import 'package:due_day/features/dashboard/presentation/pages/category_detail_page.dart';
import 'package:due_day/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:due_day/features/notifications/presentation/pages/notifications_page.dart';
import 'package:due_day/features/profile/presentation/pages/settings_page.dart';
import 'package:due_day/features/schedule/presentation/pages/schedule_page.dart';
// Pages
import 'package:due_day/features/splash/presentation/pages/splash_page.dart';
import 'package:due_day/features/statement_import/domain/entities/picked_statement_file.dart';
import 'package:due_day/features/statement_import/presentation/pages/statement_import_page.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/presentation/pages/transaction_history_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorHome = GlobalKey<NavigatorState>(
  debugLabel: 'home',
);
final GlobalKey<NavigatorState> _shellNavigatorTrans =
    GlobalKey<NavigatorState>(debugLabel: 'trans');
final GlobalKey<NavigatorState> _shellNavigatorSchedule =
    GlobalKey<NavigatorState>(debugLabel: 'schedule');
final GlobalKey<NavigatorState> _shellNavigatorSettings =
    GlobalKey<NavigatorState>(debugLabel: 'settings');

/// Builds the app router wired to [authBloc] so redirects react to auth changes.
GoRouter createAppRouter(AuthBloc authBloc) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(authBloc.stream),
    redirect: (context, state) {
      final authState = authBloc.state;
      final location = state.matchedLocation;

      final isInSplash = location == '/';
      final isInAuth = location == '/login' || location == '/signup';

      final isLoading = authState is AuthInitial || authState is AuthLoading;
      final isAuthenticated = authState is AuthAuthenticated;

      // While auth is resolving, always stay on splash
      if (isLoading) {
        // If user is on auth screen, stay there
        if (isInAuth) return null;

        return location == '/' ? null : '/';
      }

      // Auth resolved — leave splash
      if (isInSplash) {
        return isAuthenticated ? '/dashboard' : '/login';
      }

      // Authenticated users cannot visit auth screens
      if (isAuthenticated && isInAuth) {
        return '/dashboard';
      }

      // Unauthenticated users cannot visit protected screens
      if (!isAuthenticated && !isInAuth) {
        return '/login';
      }

      return null; // no redirect needed
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashPage()),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(path: '/signup', builder: (context, state) => const SignUpPage()),
      // The profile screen became the Settings tab (NAV-003).
      GoRoute(path: '/profile', redirect: (context, state) => '/settings'),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      // Declared at root level (not nested under the Transactions branch)
      // so it renders as a true full-screen route: nested branch routes
      // always sit under MainWrapperPage's Stack, which paints the
      // floating bottom nav on top of them, hiding this page's own
      // bottom action bar and muddying the account-picker modal.
      GoRoute(
        path: '/transactions/import',
        builder: (context, state) => StatementImportPage(
          initialFile: state.extra as PickedStatementFile?,
        ),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainWrapperPage(navigationShell: navigationShell);
        },
        branches: [
          // Tab 0: Home
          StatefulShellBranch(
            navigatorKey: _shellNavigatorHome,
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: 'category',
                    builder: (context, state) => CategoryDetailPage(
                      args: state.extra as CategoryDetailArgs,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Tab 1: Transactions (history). Home can preset filters through
          // `extra` (DSH-012).
          StatefulShellBranch(
            navigatorKey: _shellNavigatorTrans,
            routes: [
              GoRoute(
                path: '/transactions',
                builder: (context, state) => TransactionHistoryPage(
                  presetFilter: state.extra as TransactionFilter?,
                ),
              ),
            ],
          ),

          // Tab 2: Schedule
          StatefulShellBranch(
            navigatorKey: _shellNavigatorSchedule,
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (context, state) => const SchedulePage(),
              ),
            ],
          ),

          // Tab 3: Settings, with Accounts and Categories as sub-pages
          // (NAV-003).
          StatefulShellBranch(
            navigatorKey: _shellNavigatorSettings,
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'accounts',
                    builder: (context, state) => const AccountsPage(),
                  ),
                  GoRoute(
                    path: 'categories',
                    builder: (context, state) => const CategoriesPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
