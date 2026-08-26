import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Handles turning a picked image file into a Base64 string that is
/// guaranteed to be safely storable inside a single Firestore document.
///
/// Firestore hard-caps a document at 1 MiB (1,048,576 bytes). Base64 adds
/// ~33% overhead on top of the raw byte size, and the rest of the product
/// document (name, price, description, etc.) also needs room. So we target
/// a hard ceiling of 800,000 Base64 CHARACTERS (not bytes) for the image
/// field alone, leaving headroom for the rest of the document + Firestore's
/// own internal overhead.
class ImageUtils {
  /// Hard limit requested: final Base64 string must be strictly under this
  /// many characters.
  static const int maxBase64Chars = 800000;

  /// Compresses [file] and returns a Base64 string under [maxBase64Chars].
  /// Returns null if the image could not be compressed under the limit
  /// even at the lowest quality/resolution (extremely rare).
  static Future<String?> compressToBase64(File file) async {
    // Progressive compression passes: (quality, max width/height in px).
    // We start reasonably high quality/resolution and step down only if
    // needed, so most photos stay sharp while huge camera photos (12MP+)
    // still end up comfortably under the limit.
    const passes = [
      (quality: 85, size: 1280),
      (quality: 75, size: 1024),
      (quality: 65, size: 800),
      (quality: 55, size: 640),
      (quality: 45, size: 512),
      (quality: 35, size: 400),
      (quality: 25, size: 320),
    ];

    for (final pass in passes) {
      final bytes = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        quality: pass.quality,
        minWidth: pass.size,
        minHeight: pass.size,
        format: CompressFormat.jpeg,
      );

      if (bytes == null) continue;

      final base64Str = base64Encode(bytes);
      if (base64Str.length < maxBase64Chars) {
        return base64Str;
      }
      // Otherwise loop and try the next, more aggressive pass.
    }

    return null; // Could not get under the limit even at the lowest setting.
  }
}
