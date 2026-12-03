class AppConfig {
  static const String backendBaseUrl = String.fromEnvironment('BACKEND_BASE_URL', defaultValue: 'http://10.0.2.2:8000');
  static const double defaultGeofenceRadiusM = 50;
  static const double gpsMaxAccuracyM = 50;
  static const double gpsMaxJumpM = 150;
  static const double gpsMaxSpeedMps = 8;
  static const int gpsFixMaxAgeSeconds = 120;
  static const int fallbackFinishMinPercent = 85;
}
