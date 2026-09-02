import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Downloads WhatsApp media and either saves it to the device gallery or opens
/// it in the appropriate native app (never the browser).
class MediaSaver {
  MediaSaver._();

  static final Dio _dio = Dio();

  static Future<String> _downloadToTemp(String url, String name) async {
    final dir = await getTemporaryDirectory();
    var fileName = name.trim();
    if (fileName.isEmpty) {
      fileName = Uri.parse(url).pathSegments.isNotEmpty
          ? Uri.parse(url).pathSegments.last
          : 'file_${DateTime.now().millisecondsSinceEpoch}';
    }
    final path = '${dir.path}/$fileName';
    await _dio.download(url, path);
    return path;
  }

  /// Save an image or video to the device gallery. Throws on failure.
  static Future<void> saveToGallery(String url, {required bool isVideo, String name = ''}) async {
    final path = await _downloadToTemp(url, name);
    if (!await Gal.hasAccess()) {
      await Gal.requestAccess();
    }
    if (isVideo) {
      await Gal.putVideo(path);
    } else {
      await Gal.putImage(path);
    }
  }

  /// Download and open a file (doc/pdf/etc.) in the device's native handler.
  static Future<void> openInApp(String url, {String name = ''}) async {
    final path = await _downloadToTemp(url, name);
    await OpenFilex.open(path);
  }
}
