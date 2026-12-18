import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/screens/account_detail_screen.dart';
import '../../features/accounts/presentation/screens/account_form_screen.dart';
import '../../features/accounts/presentation/screens/accounts_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/insights/presentation/screens/financial_report_screen.dart';
import '../../features/insights/presentation/screens/insights_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';
import '../../features/transactions/presentation/screens/activity_screen.dart';
import '../../features/transactions/presentation/screens/categories_screen.dart';
import '../../features/transactions/presentation/screens/transaction_detail_screen.dart';
import '../../features/transactions/presentation/screens/transaction_form_screen.dart';
import 'main_shell_screen.dart';
import 'route_names.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RouteNames.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.activity,
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.accounts,
                builder: (context, state) => const AccountsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.insights,
                builder: (context, state) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // Accounts sub-routes (full-screen without bottom nav)
      GoRoute(
        path: RouteNames.accountNew,
        builder: (context, state) => const AccountFormScreen(),
      ),
      GoRoute(
        path: '/accounts/:id',
        builder: (context, state) => AccountDetailScreen(
          accountId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/accounts/:id/edit',
        builder: (context, state) => AccountFormScreen(
          accountId: state.pathParameters['id']!,
        ),
      ),

      // Transactions sub-routes
      GoRoute(
        path: RouteNames.transactionNew,
        builder: (context, state) {
          final typeParam = state.uri.queryParameters['type'];
          final accountIdParam = state.uri.queryParameters['accountId'];
          return TransactionFormScreen(
            initialType:
                typeParam == null ? null : TransactionType.fromDb(typeParam),
            initialAccountId: accountIdParam,
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (context, state) => TransactionDetailScreen(
          transactionId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        builder: (context, state) => TransactionFormScreen(
          transactionId: state.pathParameters['id']!,
        ),
      ),

      // Settings sub-routes
      GoRoute(
        path: RouteNames.categories,
        builder: (context, state) => const CategoriesScreen(),
      ),

      // Insights sub-routes
      GoRoute(
        path: RouteNames.financialReports,
        builder: (context, state) => const FinancialReportScreen(),
      ),
    ],
  );
});
