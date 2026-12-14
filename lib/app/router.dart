import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/admin/presentation/admin_active_reports_screen.dart';
import '../features/admin/presentation/admin_analytics_screen.dart';
import '../features/admin/presentation/admin_claim_detail_screen.dart';
import '../features/admin/presentation/admin_claim_queue_screen.dart';
import '../features/admin/presentation/admin_create_report_screen.dart';
import '../features/admin/presentation/admin_dashboard_screen.dart';
import '../features/admin/presentation/admin_handover_screen.dart';
import '../features/admin/presentation/admin_manage_reports_screen.dart';
import '../features/admin/presentation/admin_manage_rewards_screen.dart';
import '../features/admin/presentation/admin_points_hub_screen.dart';
import '../features/admin/presentation/admin_profile_screen.dart';
import '../features/admin/presentation/admin_report_detail_screen.dart';
import '../features/admin/presentation/admin_report_queue_screen.dart';
import '../features/admin/presentation/admin_reward_queue_screen.dart';
import '../features/admin/presentation/admin_shell_screen.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/splash_screen.dart';
import '../features/claims/presentation/claim_detail_screen.dart';
import '../features/claims/presentation/form_claim_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/home/presentation/main_shell_screen.dart';
import '../features/leaderboard/presentation/leaderboard_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/reports/presentation/case_history_screen.dart';
import '../features/reports/presentation/explore_screen.dart';
import '../features/reports/presentation/form_report_screen.dart';
import '../features/reports/presentation/my_reports_screen.dart';
import '../features/reports/presentation/report_detail_screen.dart';
import '../features/reports/presentation/tracking_report_screen.dart';
import '../features/rewards/presentation/my_vouchers_screen.dart';
import '../features/rewards/presentation/reward_catalog_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  final Ref _ref;

  _RouterRefreshNotifier(this._ref) {
    _ref.listen(currentAuthUserProvider, (_, _) => notifyListeners());
    _ref.listen(currentUserProfileProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/edit-profile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/create-report',
        builder: (context, state) {
          final type = state.uri.queryParameters['type'] ?? 'lost';
          final itemName = state.uri.queryParameters['itemName'];
          final desc = state.uri.queryParameters['desc'];
          return FormReportScreen(
            initialReportType: type,
            initialItemName: itemName,
            initialDescription: desc,
          );
        },
      ),
      GoRoute(
        path: '/case-history',
        builder: (context, state) => const CaseHistoryScreen(),
      ),
      GoRoute(
        path: '/report/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ReportDetailScreen(reportId: id);
        },
      ),
      GoRoute(
        path: '/tracking/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return TrackingReportScreen(reportId: id);
        },
      ),
      GoRoute(
        path: '/claim/:reportId',
        builder: (context, state) {
          final reportId = state.pathParameters['reportId'] ?? '';
          return FormClaimScreen(reportId: reportId);
        },
      ),
      GoRoute(
        path: '/claim-detail/:claimId',
        builder: (context, state) {
          final claimId = state.pathParameters['claimId'] ?? '';
          return ClaimDetailScreen(claimId: claimId);
        },
      ),
      GoRoute(
        path: '/rewards',
        builder: (context, state) => const RewardCatalogScreen(),
      ),
      GoRoute(
        path: '/my-vouchers',
        builder: (context, state) => const MyVouchersScreen(),
      ),
      GoRoute(
        path: '/leaderboard',
        builder: (context, state) => const LeaderboardScreen(),
      ),

      // Admin Routes (Sub-pages pushed over shell)
      GoRoute(
        path: '/admin/create-report',
        builder: (context, state) {
          final type = state.uri.queryParameters['type'] ?? 'found';
          return AdminCreateReportScreen(initialReportType: type);
        },
      ),
      GoRoute(
        path: '/admin/reports',
        builder: (context, state) => const AdminReportQueueScreen(),
      ),
      GoRoute(
        path: '/admin/active-reports',
        builder: (context, state) => const AdminActiveReportsScreen(),
      ),
      GoRoute(
        path: '/admin/analytics',
        builder: (context, state) => const AdminAnalyticsScreen(),
      ),
      GoRoute(
        path: '/admin/reports/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return AdminReportDetailScreen(reportId: id);
        },
      ),
      GoRoute(
        path: '/admin/claims',
        builder: (context, state) => const AdminClaimQueueScreen(),
      ),
      GoRoute(
        path: '/admin/claims/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return AdminClaimDetailScreen(claimId: id);
        },
      ),
      GoRoute(
        path: '/admin/handover/:claimId',
        builder: (context, state) {
          final claimId = state.pathParameters['claimId'] ?? '';
          return AdminHandoverScreen(claimId: claimId);
        },
      ),
      GoRoute(
        path: '/admin/rewards',
        builder: (context, state) => const AdminRewardQueueScreen(),
      ),
      GoRoute(
        path: '/admin/rewards/manage',
        builder: (context, state) => const AdminManageRewardsScreen(),
      ),

      // Admin Shell Route with 4 bottom navigation tabs + center '+'
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                builder: (context, state) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/manage-reports',
                builder: (context, state) => const AdminManageReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/points',
                builder: (context, state) => const AdminPointsHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/profile',
                builder: (context, state) => const AdminProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Student Shell Route with 4 bottom navigation tabs
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/my-reports',
                builder: (context, state) => const MyReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    redirect: (context, state) {
      final user = ref.read(currentAuthUserProvider);
      final profileAsync = ref.read(currentUserProfileProvider);
      final location = state.matchedLocation;
      final isAuthRoute = location == '/login' ||
          location == '/register' ||
          location == '/forgot-password';
      final isSplash = location == '/splash';

      if (isSplash) {
        return null;
      }

      // If user is not logged in and not on an auth route, go to login
      if (user == null) {
        return isAuthRoute ? null : '/login';
      }

      // Wait until the user profile finishes loading before routing by role
      if (profileAsync.isLoading) {
        return null;
      }

      final profile = profileAsync.asData?.value;
      final isAdmin = profile?.isAdmin ?? false;
      final isStudentShellRoute = location == '/home' ||
          location == '/explore' ||
          location == '/my-reports' ||
          location == '/profile';

      // If user is logged in and trying to go to login/register, redirect by role
      if (isAuthRoute) {
        return isAdmin ? '/admin' : '/home';
      }

      // Admin users always stay in the dedicated Admin Portal as their main app
      if (isAdmin && isStudentShellRoute) {
        return '/admin';
      }

      // If non-admin tries to access /admin
      if (!isAdmin && location.startsWith('/admin')) {
        return '/home';
      }

      return null;
    },
  );
});
