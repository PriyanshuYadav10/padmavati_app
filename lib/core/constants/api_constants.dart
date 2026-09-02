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
    defaultValue: 'https://padmavati.argusinfotech.com/api',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Endpoints
  static const String contacts = '/contacts';
  static const String contactSearch = '/contacts/search';
  static const String settings = '/settings';
  static const String health = '/health';

  // WhatsApp Cloud API
  static const String waConversations = '/wa/conversations';
  static const String waSend = '/wa/send';
  static const String waSendMedia = '/wa/send-media';
  static const String waUpload = '/wa/upload';
  static const String waSendBulk = '/wa/send-bulk';
  static const String waMarkRead = '/wa/mark-read';
  static const String waGallery = '/wa/gallery';
  static const String waTemplates = '/wa/templates';
  static const String waDevice = '/wa/device';

  static String waMessages(int conversationId) =>
      '/wa/conversations/$conversationId/messages';
}
