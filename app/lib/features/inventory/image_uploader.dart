import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'image_resize.dart';

/// Lets the admin pick a product photo.
///
/// Android: camera or gallery. Windows/Linux: file picker.
/// Returns the raw file bytes, or null when the user cancels.
Future<Uint8List?> pickProductPhoto({bool camera = false}) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 100,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }

  final file = await FilePicker.pickFile(type: FileType.image);
  if (file == null) return null;
  return file.readAsBytes();
}

class UploadedPhoto {
  const UploadedPhoto({required this.imagePath, required this.thumbPath});

  final String imagePath;
  final String thumbPath;
}

/// Shrinks, uploads and returns the two storage paths for a product photo.
///
/// Paths follow `product-images/{product_id}/{id}.jpg` and `{id}_thumb.jpg`.
class ProductImageStorage {
  ProductImageStorage(this._client);

  static const bucketName = 'product-images';
  final SupabaseClient _client;

  Future<UploadedPhoto> upload(
    String productId,
    Uint8List originalBytes,
  ) async {
    final bucket = _client.storage.from(bucketName);
    final processed = await processImageInIsolate(originalBytes);
    final token = _newToken();
    final imagePath = '$productId/$token.jpg';
    final thumbPath = '$productId/${token}_thumb.jpg';

    await bucket.uploadBinary(
      imagePath,
      processed.full,
      fileOptions: const FileOptions(contentType: 'image/jpeg'),
    );
    try {
      await bucket.uploadBinary(
        thumbPath,
        processed.thumb,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
    } catch (_) {
      // Do not leave a half-uploaded photo behind.
      await delete([imagePath]);
      rethrow;
    }
    return UploadedPhoto(imagePath: imagePath, thumbPath: thumbPath);
  }

  Future<void> delete(Iterable<String> paths) async {
    final list = paths.where((p) => p.trim().isNotEmpty).toSet().toList();
    if (list.isEmpty) return;
    try {
      await _client.storage.from(bucketName).remove(list);
    } catch (_) {
      // Replacing a photo should not fail just because cleanup did.
    }
  }

  String? publicUrl(String? path) {
    final p = path?.trim();
    if (p == null || p.isEmpty) return null;
    return _client.storage.from(bucketName).getPublicUrl(p);
  }

  String _newToken() {
    final rand = Random.secure();
    final buf = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buf.write(rand.nextInt(16).toRadixString(16));
    }
    return buf.toString();
  }
}
