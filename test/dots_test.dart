import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/dots.dart';

void main() {
  test('Пустой фон и отсутствие изображения', () {
    expect(scanDots({}), isEmpty);
    expect(scanDots({'width': 400, 'pixels': Uint8List(400 * 400)}), isEmpty);
  });
  test('Строка, напечатанная отдельными точками', () {
    const w = 260;
    final image = Uint8List(w * 140)..fillRange(0, w * 140, 190);
    void dot(int x, int y) {
      for (int i = -1; i <= 1; i++) {
        for (int j = -1; j <= 1; j++) {
          image[(y + i) * w + x + j] = 45;
        }
      }
    }

    const shapes = [
      '2622227',
      '2512447',
      '2555552',
      '2552552',
      '2512447',
      '7112244',
    ];
    dot(100, 80);
    dot(130, 80);
    for (int k = 0; k < 6; k++) {
      for (int y = 0; y < 7; y++) {
        for (int x = 0; x < 3; x++) {
          if ((int.parse(shapes[k][y]) & (4 >> x)) != 0) {
            dot(
              [80, 90, 110, 120, 140, 150][k] +
                  (x - 1) * 3 +
                  ((6 - y) * .4).round(),
              80 - ((6 - y) * 4.6).round(),
            );
          }
        }
      }
    }
    expect(scanDots({'width': w, 'pixels': image}), contains('12.08.27'));
  });
}
