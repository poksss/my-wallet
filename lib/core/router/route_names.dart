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
}
