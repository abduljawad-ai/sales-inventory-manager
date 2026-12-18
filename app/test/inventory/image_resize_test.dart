import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shopstock/features/inventory/image_resize.dart';

Uint8List _png(int width, int height) {
  final canvas = img.Image(width: width, height: height);
  img.fill(canvas, color: img.ColorRgb8(120, 80, 200));
  return img.encodePng(canvas);
}

void main() {
  test('shrinks a wide photo to 1024 full and 256 thumb', () {
    final out = processImageBytes(_png(2000, 1000));

    final full = img.decodeJpg(out.full)!;
    final thumb = img.decodeJpg(out.thumb)!;
    expect(full.width, 1024);
    expect(full.height, 512);
    expect(thumb.width, 256);
    expect(thumb.height, 128);
  });

  test('shrinks a tall photo by height', () {
    final out = processImageBytes(_png(300, 900));

    final full = img.decodeJpg(out.full)!;
    expect(full.width, 300);
    expect(full.height, 900);
    final thumb = img.decodeJpg(out.thumb)!;
    expect(thumb.height, 256);
    expect(thumb.width, 85);
  });

  test('keeps a small image at its own size', () {
    final out = processImageBytes(_png(100, 80));
    final full = img.decodeJpg(out.full)!;
    final thumb = img.decodeJpg(out.thumb)!;
    expect(full.width, 100);
    expect(full.height, 80);
    expect(thumb.width, 100);
  });

  test('rejects bytes that are not an image', () {
    expect(
      () => processImageBytes(Uint8List.fromList([1, 2, 3, 4])),
      throwsFormatException,
    );
  });
}
