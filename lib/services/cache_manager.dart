import 'dart:io';
import 'package:path_provider/path_provider.dart';

class CacheManager {
  Future<String> getCacheSize() async {
    try {
      final tempDir = await getTemporaryDirectory();
      int totalSize = 0;
      
      if (await tempDir.exists()) {
        await for (var file in tempDir.list(recursive: true, followLinks: false)) {
          if (file is File) {
            totalSize += await file.length();
          }
        }
      }
      
      return _formatSize(totalSize);
    } catch (e) {
      return "0 B";
    }
  }

  Future<void> clearCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
         await for (var file in tempDir.list(recursive: false)) {
           // Don't delete directories that might be critical immediately, 
           // but for temp dir usually safe to delete content.
           // However, let's delete files safely.
           try {
             if (file is File) {
               await file.delete();
             } else if (file is Directory) {
               await file.delete(recursive: true);
             }
           } catch (_) {}
         }
      }
    } catch (e) {
      // ignore
    }
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    var i = (bytes.bitLength - 1) ~/ 10; // Log2 approx
    // simplified loop
    var value = bytes.toDouble();
    var suffixIndex = 0;
    while (value >= 1024 && suffixIndex < suffixes.length - 1) {
      value /= 1024;
      suffixIndex++;
    }
    return '${value.toStringAsFixed(2)} ${suffixes[suffixIndex]}';
  }
}
