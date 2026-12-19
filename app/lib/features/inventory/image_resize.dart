import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Result of shrinking a product photo on the device (plan section 11).
class ProcessedImage {
  const ProcessedImage({required this.full, required this.thumb});

  /// Max 1024 px long edge, JPEG quality ~80.
  final Uint8List full;

  /// Max 256 px long edge, JPEG quality ~80.
  final Uint8List thumb;
}

const int _fullEdge = 1024;
const int _thumbEdge = 256;
const int _jpegQuality = 80;

/// Shrinks [bytes] to a full image and a thumbnail. Pure + synchronous so it
/// can run inside a background isolate (see [processImageInIsolate]).
ProcessedImage processImageBytes(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('not_an_image');
  }
  final upright = img.bakeOrientation(decoded);

  final full = _fit(upright, _fullEdge);
  final thumb = _fit(upright, _thumbEdge);

  return ProcessedImage(
    full: img.encodeJpg(full, quality: _jpegQuality),
    thumb: img.encodeJpg(thumb, quality: _jpegQuality),
  );
}

img.Image _fit(img.Image source, int maxEdge) {
  final longest = source.width >= source.height ? source.width : source.height;
  if (longest <= maxEdge) return source;
  if (source.width >= source.height) {
    return img.copyResize(
      source,
      width: maxEdge,
      interpolation: img.Interpolation.average,
    );
  }
  return img.copyResize(
    source,
    height: maxEdge,
    interpolation: img.Interpolation.average,
  );
}

/// Runs [processImageBytes] in a background isolate so the UI stays smooth.
/// Web has no isolates, so it runs on the main thread there.
Future<ProcessedImage> processImageInIsolate(Uint8List bytes) {
  if (kIsWeb) return Future.value(processImageBytes(bytes));
  return Isolate.run(() => processImageBytes(bytes));
}
