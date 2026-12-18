abstract final class RouteNames {
  static const String home = '/home';
  static const String activity = '/activity';
  static const String accounts = '/accounts';
  static const String insights = '/insights';
  static const String settings = '/settings';

  // Phase 2 sub-routes
  static const String accountNew = '/accounts/new';
  static String accountDetail(String id) => '/accounts/$id';
  static String accountEdit(String id) => '/accounts/$id/edit';

  static const String transactionNew = '/transactions/new';
  static String transactionDetail(String id) => '/transactions/$id';
  static String transactionEdit(String id) => '/transactions/$id/edit';

  static const String categories = '/settings/categories';
  static const String financialReports = '/insights/reports';

  // Phase 4 sub-routes (Financial Planning)
  static const String budgets = '/budgets';
  static const String netWorth = '/net-worth';
  static String assetDetail(String id) => '/net-worth/assets/$id';
  static String liabilityDetail(String id) => '/net-worth/liabilities/$id';
  static const String goals = '/goals';
  static String goalDetail(String id) => '/goals/$id';
  static const String recurring = '/recurring';

  // Phase 5 sub-routes (Security & Backup)
  static const String securitySettings = '/settings/security';
  static const String backupRestore = '/settings/backup';
}
