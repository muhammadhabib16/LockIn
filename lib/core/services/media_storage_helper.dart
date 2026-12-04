import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class MediaStorageHelper {
  MediaStorageHelper({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<Directory> _mediaDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'popup_media'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String?> pickAndSaveImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;
    return _copyToPrivateStorage(picked.path, fallbackExt: '.jpg');
  }

  Future<String?> pickAndSaveVideo() async {
    final picked = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(seconds: 30),
    );
    if (picked == null) return null;
    return _copyToPrivateStorage(picked.path, fallbackExt: '.mp4');
  }

  Future<void> clearPopupMedia() async {
    final dir = await _mediaDir();
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File) {
        try {
          await entity.delete();
        } catch (_) {
          // Abaikan jika file sudah terhapus
        }
      }
    }
  }

  Future<String> _copyToPrivateStorage(
    String sourcePath, {
    required String fallbackExt,
  }) async {
    await clearPopupMedia();
    final dir = await _mediaDir();
    final ext = p.extension(sourcePath).isNotEmpty
        ? p.extension(sourcePath)
        : fallbackExt;
    final fileName = 'popup_${DateTime.now().millisecondsSinceEpoch}$ext';
    final destPath = p.join(dir.path, fileName);
    final copied = await File(sourcePath).copy(destPath);
    return copied.path;
  }
}

final mediaStorageHelperProvider = Provider<MediaStorageHelper>((ref) {
  return MediaStorageHelper();
});
