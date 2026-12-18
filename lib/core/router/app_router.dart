import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/screens/account_detail_screen.dart';
import '../../features/accounts/presentation/screens/account_form_screen.dart';
import '../../features/accounts/presentation/screens/accounts_screen.dart';
import '../../features/backup/presentation/screens/backup_restore_screen.dart';
import '../../features/budgets/presentation/screens/budgets_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/goals/presentation/screens/goals_screen.dart';
import '../../features/insights/presentation/screens/financial_report_screen.dart';
import '../../features/insights/presentation/screens/insights_screen.dart';
import '../../features/net_worth/presentation/screens/assets_liabilities_screen.dart';
import '../../features/net_worth/presentation/screens/net_worth_detail_screens.dart';
import '../../features/security/presentation/screens/security_settings_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/transactions/domain/entities/transaction_entity.dart';
import '../../features/transactions/presentation/screens/activity_screen.dart';
import '../../features/transactions/presentation/screens/categories_screen.dart';
import '../../features/transactions/presentation/screens/recurring_transactions_screen.dart';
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

      // Phase 4: Financial Planning sub-routes
      GoRoute(
        path: RouteNames.budgets,
        builder: (context, state) => const BudgetsScreen(),
      ),
      GoRoute(
        path: RouteNames.netWorth,
        builder: (context, state) => const AssetsLiabilitiesScreen(),
      ),
      GoRoute(
        path: '/net-worth/assets/:id',
        builder: (context, state) => AssetDetailScreen(
          assetId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/net-worth/liabilities/:id',
        builder: (context, state) => LiabilityDetailScreen(
          liabilityId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RouteNames.goals,
        builder: (context, state) => const GoalsScreen(),
      ),
      GoRoute(
        path: '/goals/:id',
        builder: (context, state) => GoalDetailScreen(
          goalId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RouteNames.recurring,
        builder: (context, state) => const RecurringTransactionsScreen(),
      ),

      // Phase 5: Security & Backup sub-routes
      GoRoute(
        path: RouteNames.securitySettings,
        builder: (context, state) => const SecuritySettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.backupRestore,
        builder: (context, state) => const BackupRestoreScreen(),
      ),
    ],
  );
});
