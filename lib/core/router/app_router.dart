import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../theme/theme.dart';

import '../providers/auth_provider.dart';
import '../../features/auth/presentation/screens/admin_login_screen.dart';
import '../../features/admins/presentation/screens/admin_accounts_screen.dart';
import '../../features/dashboard/presentation/screens/admin_shell_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_overview_screen.dart';
import '../../features/institutes/presentation/screens/admin_institutes_screen.dart';
import '../../features/institutes/presentation/screens/add_institute_screen.dart';
import '../../features/institutes/presentation/screens/edit_institute_screen.dart';
import '../../features/institutes/data/models/institute_model.dart';
import '../../features/countries/presentation/screens/admin_countries_screen.dart';
import '../../features/services/presentation/screens/admin_services_screen.dart';
import '../../features/countries/presentation/screens/add_country_screen.dart';
import '../../features/housing/presentation/screens/admin_housing_screen.dart';
import '../../features/housing/presentation/screens/add_housing_screen.dart';
import '../../features/housing/presentation/screens/edit_housing_screen.dart';
import '../../features/users/presentation/screens/admin_users_screen.dart';
import '../../features/settings/presentation/screens/admin_settings_screen.dart';
import '../../features/settings/presentation/screens/admin_how_it_works_screen.dart';
import '../../features/settings/presentation/screens/admin_company_info_screen.dart';

// ─── Route Names ────────────────────────────────────────────────────────────
abstract class AppRoutes {
  static const String login = '/login';
  static const String dashboard = '/';
  static const String admins = '/admins';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

// ─── Router Provider ────────────────────────────────────────────────────────
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.dashboard,
    debugLogDiagnostics: false,
    
    redirect: (context, state) {
      // Handle auth redirect logic
      final isLoggingIn = state.uri.path == AppRoutes.login;
      
      return authState.when(
        data: (user) {
          if (user == null) {
            // Unauthenticated
            return isLoggingIn ? null : AppRoutes.login;
          }
          // Authenticated
          if (isLoggingIn) {
            return AppRoutes.dashboard;
          }
          return null; // Let them go wherever
        },
        error: (_, __) => isLoggingIn ? null : AppRoutes.login,
        loading: () => null, // Wait for state to load
      );
    },
    
    routes: [
      // ── Auth Routes ───────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (ctx, state) => _fade(state, const AdminLoginScreen()),
      ),

      // ── Dashboard Routes (Shell) ──────────────────────────────────────────
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return AdminShellScreen(child: child);
        },
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            name: 'dashboard',
            pageBuilder: (ctx, state) => _fade(state, const DashboardOverviewScreen()),
          ),
          GoRoute(
            path: '/institutes',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminInstitutesScreen()),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const AddInstituteScreen(),
              ),
              GoRoute(
                path: 'edit/:id',
                builder: (context, state) {
                  final institute = state.extra as InstituteModel;
                  return EditInstituteScreen(institute: institute);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/countries',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminCountriesScreen()),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const AddCountryScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/services',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminServicesScreen()),
          ),
          GoRoute(
            path: '/housing',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminHousingScreen()),
            routes: [
              GoRoute(
                path: 'add',
                builder: (context, state) => const AddHousingScreen(),
              ),
              GoRoute(
                path: 'edit/:id',
                builder: (context, state) {
                  final option = state.extra as HousingOption;
                  return EditHousingScreen(option: option);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/users',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminUsersScreen()),
          ),
          GoRoute(
            path: '/admins',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminAccountsScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminSettingsScreen()),
          ),
          GoRoute(
            path: '/company-info',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminCompanyInfoScreen()),
          ),
          GoRoute(
            path: '/how-it-works',
            pageBuilder: (context, state) => const NoTransitionPage(child: AdminHowItWorksScreen()),
          ),
        ],
      ),
    ],
    
    errorBuilder: (context, state) => _NotFoundScreen(error: state.error),
  );
});

// ─── Transition Builders ────────────────────────────────────────────────────
CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 350),
      transitionsBuilder: (context, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );

// ─── 404 Screen ─────────────────────────────────────────────────────────────
class _NotFoundScreen extends StatelessWidget {
  final Exception? error;
  const _NotFoundScreen({this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B2A4A),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline_rounded, color: AppColors.coral, size: AppDimens.icon2xl),
              SizedBox(height: AppDimens.s6),
              Text('Page Not Found', style: AppTextStyles.h2.copyWith(color: AppColors.white)),
              SizedBox(height: AppDimens.s8),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.dashboard),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
                child: const Text('Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
