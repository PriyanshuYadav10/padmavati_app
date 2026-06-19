/// Backend API configuration.
///
/// NOTE on base URLs while developing (backend default port is 4000):
///   - Android emulator  -> http://10.0.2.2:4000/api  (host loopback)
///   - iOS simulator     -> http://localhost:4000/api
///   - Physical device   -> http://YOUR_LAN_IP:4000/api
///
/// You can override at build/run time with:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:4000/api
class ApiConstants {
  ApiConstants._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000/api',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Endpoints
  static const String vendors = '/vendors';
  static const String vendorSearch = '/vendors/search';
  static const String settings = '/settings';
  static const String health = '/health';
}
