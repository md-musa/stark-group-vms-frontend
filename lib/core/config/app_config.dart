class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const bool isDemoCredentialsEnabled = true;

  static const String demoAdminEmail = String.fromEnvironment(
    'DEMO_ADMIN_EMAIL',
    defaultValue: 'musa.admin@gmail.com',
  );

  static const String demoAdminPassword = String.fromEnvironment(
    'DEMO_ADMIN_PASSWORD',
    defaultValue: 'Use-A-New-Unique-Password-Here7!',
  );

  static const String authLoginEndpoint = '/api/auth/login';
  static const String authRefreshEndpoint = '/api/auth/refresh';
  static const String authLogoutEndpoint = '/api/auth/logout';
  static const String authMeEndpoint = '/api/auth/me';
  static const String adminsEndpoint = '/api/admins';

  static const String vehiclesEndpoint = '/api/vehicles';
  static String vehicleByIdEndpoint(int id) => '$vehiclesEndpoint/$id';
  static String vehicleStatusEndpoint(int id) => '$vehiclesEndpoint/$id/status';
  static String vehicleDriverEndpoint(int vehicleId) =>
      '$vehiclesEndpoint/$vehicleId/driver';

  static const String driversEndpoint = '/api/drivers';
  static String driverByIdEndpoint(int id) => '$driversEndpoint/$id';

  static const String documentsEndpoint = '/api/documents';
  static String vehicleDocumentsEndpoint(int vehicleId) =>
      '$vehiclesEndpoint/$vehicleId/documents';
  static String documentByIdEndpoint(int documentId) =>
      '$documentsEndpoint/$documentId';
  static String documentDownloadEndpoint(int documentId) =>
      '$documentsEndpoint/$documentId/download';

  static const String maintenanceEndpoint = '/api/maintenance';
  static String vehicleMaintenanceEndpoint(int vehicleId) =>
      '$vehiclesEndpoint/$vehicleId/maintenance';
  static String maintenanceByIdEndpoint(int recordId) =>
      '$maintenanceEndpoint/$recordId';

  static const String dashboardEndpoint = '/api/dashboard';
  static const String dashboardSummaryEndpoint = '$dashboardEndpoint/summary';
  static const String dashboardDocumentExpiryEndpoint =
      '$dashboardEndpoint/documents/expiry';
  static const String dashboardMaintenanceEndpoint =
      '$dashboardEndpoint/maintenance';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 15);
}
