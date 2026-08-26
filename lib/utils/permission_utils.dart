import 'package:permission_handler/permission_handler.dart';

/// Centralized permission requests so every screen (Add Product, QR Scanner)
/// asks the same way and shows the same "please enable in settings" fallback.
class PermissionUtils {
  /// Requests Camera permission. Returns true if granted.
  static Future<bool> requestCamera() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Requests gallery/photo access. On Android 13+ this maps to
  /// READ_MEDIA_IMAGES (via Permission.photos), and to storage permission
  /// on Android 12 and below.
  static Future<bool> requestGallery() async {
    final photos = await Permission.photos.request();
    if (photos.isGranted || photos.isLimited) return true;

    // Older Android versions fall back to the classic storage permission.
    final storage = await Permission.storage.request();
    return storage.isGranted;
  }

  /// True if a permission was permanently denied, meaning we should send
  /// the user to app settings instead of asking again.
  static Future<bool> isPermanentlyDenied(Permission permission) async {
    return permission.isPermanentlyDenied;
  }

  static Future<void> openSettings() => openAppSettings();
}
