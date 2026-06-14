class AppStrings {
  AppStrings._();

  // App General
  static const String appName = 'CFT Calculator';
  static const String appTagline = 'Match Factory Timber Logger';

  // SQLite Schema constants
  static const String dbName = 'cft_calculator.db';
  static const String tableMigrations = 'migrations';
  static const String tableSessions = 'sessions';
  static const String tableEntries = 'log_entries';
  static const String tablePricing = 'pricing';

  // Routing Paths & Names
  static const String pathLogin = '/login';
  static const String pathEntry = '/entry';
  static const String pathReview = '/review';
  static const String pathExport = '/export';
  static const String pathHistory = '/history';

  static const String nameLogin = 'login';
  static const String nameEntry = 'entry';
  static const String nameReview = 'review';
  static const String nameExport = 'export';
  static const String nameHistory = 'history';

  // Warnings
  static const String warningLowCFT = 'Low Timber Volume (CFT < 10.0)';
}
