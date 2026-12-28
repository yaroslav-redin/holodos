import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/visual.dart';

Future<Uint8List> logo(int size) async {
  final recorder = PictureRecorder();
  const Logo().paint(Canvas(recorder), Size.square(size.toDouble()));
  final pic = recorder.endRecording();
  final image = await pic.toImage(size, size);
  final bytes = (await image.toByteData(
    format: ImageByteFormat.png,
  ))!.buffer.asUint8List();
  image.dispose();
  pic.dispose();
  return bytes;
}

void main() {
  testWidgets('Значки запуска Android и Windows', (t) async {
    await t.runAsync(() async {
      final png = await logo(256);
      expect(png.take(4), [137, 80, 78, 71]);
      if (!const bool.fromEnvironment('LAUNCHER')) return;
      for (final e in {
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      }.entries) {
        await File(
          'android/app/src/main/res/mipmap-${e.key}/ic_launcher.png',
        ).writeAsBytes(await logo(e.value));
      }
      const sizes = [16, 24, 32, 48, 64, 128, 256];
      final header = ByteData(6 + 16 * sizes.length)
        ..setUint16(2, 1, Endian.little)
        ..setUint16(4, sizes.length, Endian.little);
      final data = BytesBuilder();
      for (final (i, n) in sizes.indexed) {
        final offset = 6 + 16 * i;
        final pixels = await logo(n);
        header
          ..setUint8(offset, n % 256)
          ..setUint8(offset + 1, n % 256)
          ..setUint16(offset + 4, 1, Endian.little)
          ..setUint16(offset + 6, 32, Endian.little)
          ..setUint32(offset + 8, pixels.length, Endian.little)
          ..setUint32(
            offset + 12,
            header.lengthInBytes + data.length,
            Endian.little,
          );
        data.add(pixels);
      }
      await File(
        'windows/runner/resources/app_icon.ico',
      ).writeAsBytes([...header.buffer.asUint8List(), ...data.takeBytes()]);
      await File('dist/logo.png').writeAsBytes(png);
    });
  });
}
