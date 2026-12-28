import 'dart:math';
import 'dart:typed_data';

List<String> scanDots(Map<Object?, Object?> data) {
  final gray = data['pixels'] as Uint8List?;
  if (gray == null) return [];
  final w = data['width'] as int, h = gray.length ~/ w;
  // Dense print needs a smaller sampling grid. Prefer a scale that recovers
  // both lines before falling back to single-line readings.
  final ratio = max(w, h) / 450;
  List<String> best = [];
  for (final step in {
    max(1, ratio.round()),
    max(1, ratio.floor()),
    max(1, ratio.ceil()),
    1,
  }) {
    final width = w ~/ step, height = h ~/ step;
    final pixels = step == 1 ? gray : Uint8List(width * height);
    if (step > 1) {
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          int sum = 0;
          for (int j = 0; j < step; j++) {
            final start = (y * step + j) * w + x * step;
            for (int i = 0; i < step; i++) {
              sum += gray[start + i];
            }
          }
          pixels[y * width + x] = sum ~/ (step * step);
        }
      }
    }
    final matches = dotDates(pixels, width, height);
    if (matches.length > best.length) best = matches;
    if (best.length >= 2) break;
  }
  return best;
}

// Seven print rows, with optional diagonal strokes.
const _digits = [
  ['2555552', '2555557'],
  ['2622227', '2622222'],
  ['2512457', '2512447', '2511247', '2512647'],
  ['6112116', '7112116'],
  ['1155711', '1355711'],
  ['7446116'],
  ['1247552', '1246552', '2246552', '3446552'],
  ['7112244', '7112444', '7112222'],
  ['2552552'],
  ['2553112', '2553116', '2552112', '2552116'],
];

class _Point {
  final int x, y, size;
  _Point(this.x, this.y, this.size);
}

// Locate isolated punctuation by adaptive contrast, then use the distance
// between the two full stops to estimate the pitch of all six digits.
List<String> dotDates(Uint8List gray, int w, int h) {
  if (w < 60 || h < 16 || gray.length != w * h) return [];
  final ink = Uint8List(gray.length);
  final integral = Uint32List((w + 1) * (h + 1));
  final stride = w + 1;
  for (int y = 0; y < h; y++) {
    int row = 0;
    for (int x = 0; x < w; x++) {
      row += gray[y * w + x];
      integral[(y + 1) * stride + x + 1] = integral[y * stride + x + 1] + row;
    }
  }
  final r = max(6, min(w, h) ~/ 65);
  for (int y = 0; y < h; y++) {
    final a = max(0, y - r) * stride, b = min(h, y + r + 1) * stride;
    for (int x = 0; x < w; x++) {
      final l = max(0, x - r), u = min(w, x + r + 1);
      final mean =
          (integral[b + u] -
              integral[b + l] -
              integral[a + u] +
              integral[a + l]) /
          ((u - l) * ((b - a) ~/ stride));
      if (mean - gray[y * w + x] > 32) ink[y * w + x] = 1;
    }
  }
  final dots = <_Point>[];
  final stack = <int>[];
  for (int j = 0; j < ink.length; j++) {
    if (ink[j] != 1) continue;
    int l = w, t = h, right = 0, bottom = 0, n = 0;
    stack.add(j);
    ink[j] = 2;
    while (stack.isNotEmpty) {
      final i = stack.removeLast(), x = i % w, y = i ~/ w;
      n++;
      l = min(l, x);
      right = max(right, x);
      t = min(t, y);
      bottom = max(bottom, y);
      for (final k in [i - 1, i + 1, i - w, i + w]) {
        if (k >= 0 && k < ink.length && ink[k] == 1) {
          stack.add(k);
          ink[k] = 2;
        }
      }
    }
    final size = max(right - l, bottom - t) + 1;
    if (n < 3 ||
        size > max(8, w ~/ 25) ||
        min(right - l, bottom - t) + 1 < size * .48) {
      continue;
    }
    final x = (l + right) ~/ 2, y = (t + bottom) ~/ 2;
    if (y < 3 * size || x < size * 3 || w - x < size * 4) continue;
    bool clear = true;
    for (int yy = t - size; yy < t - 1 && clear; yy++) {
      for (int xx = l - size ~/ 2; xx <= right + size ~/ 2; xx++) {
        if (ink[yy * w + xx] != 0) {
          clear = false;
          break;
        }
      }
    }
    if (clear) dots.add(_Point(x, y, size));
  }
  dots.sort((a, b) => a.x.compareTo(b.x));
  final hits = <(int, int, int, String)>[];
  int attempts = 0;
  for (int i = 0; i < dots.length && attempts < 450; i++) {
    final a = dots[i];
    for (int j = i + 1; j < dots.length; j++) {
      final b = dots[j], d = b.x - a.x, dy = b.y - a.y;
      if (d > 25 * a.size || d > w * .32) break;
      if (d < 5 * a.size ||
          d < 5 * b.size ||
          d > 25 * b.size ||
          dy.abs() > d * .12 ||
          a.x < d * .65 ||
          w - b.x < d * .65) {
        continue;
      }

      if (d < 20) continue;
      if (++attempts > 450) break;
      for (final tall in [true, false]) {
        final pitch = tall ? d * .33 : d * .39;
        for (final factor
            in tall ? [.86, .90, .94, .98] : [.34, .36, .38, .40]) {
          final height = d * factor;
          if (a.y < height + 2) continue;
          int total = 0;
          String result = '';
          for (int k = 0; k < 6; k++) {
            final offset =
                (k < 2
                        ? -2 + k
                        : k < 4
                        ? k - 1
                        : k - 3) *
                    pitch +
                (k >= 4 ? d : 0);
            final cx =
                    a.x +
                    offset -
                    (!tall && k.isOdd && k < 4
                        ? pitch * (k == 3 ? .2 : .13)
                        : 0),
                cy = a.y + dy * offset / d;
            final sx = pitch * (tall ? .32 : .34);
            double score = 1;
            int digit = -1;
            for (final shift in [-.20, -.10, 0.0, .10, .20]) {
              for (final v in [-.05, 0.0, .05]) {
                int mask = 0;
                for (int row = 0; row < 7; row++) {
                  final yy = (cy + height * v - height * (6 - row) / 6).round();
                  for (int col = -1; col <= 1; col++) {
                    final xx =
                        (cx +
                                shift * pitch +
                                col * sx +
                                height * .09 * (6 - row) / 6)
                            .round();
                    mask <<= 1;
                    if (xx < 1 || xx >= w - 1 || yy < 1 || yy >= h - 1) {
                      continue;
                    }
                    final p = yy * w + xx;
                    if (ink[p] != 0 ||
                        ink[p + 1] != 0 ||
                        ink[p - 1] != 0 ||
                        ink[p - w] != 0 ||
                        ink[p + w] != 0) {
                      mask++;
                    }
                  }
                }
                for (int z = 0; z < 10; z++) {
                  for (final shape in _masks[z]) {
                    final cost =
                        _count(shape ^ mask) / (_count(shape) + _count(mask)) +
                        shift.abs() * .15 +
                        v.abs() * .25;
                    if (cost < score) {
                      score = cost;
                      digit = z;
                    }
                  }
                }
              }
            }
            final best = (score * 100).round();
            total += best;
            if (total > 68 || best > 34) break;

            result += '$digit';
          }
          if (result.length == 6 && total <= 68) {
            final dd = int.parse(result.substring(0, 2)),
                mm = int.parse(result.substring(2, 4)),
                yy = int.parse(result.substring(4)) + 2000;
            if (mm >= 1 &&
                mm <= 12 &&
                dd >= 1 &&
                dd <= DateTime(yy, mm + 1, 0).day) {
              hits.add((
                total,
                a.x,
                a.y,
                '${result.substring(0, 2)}.${result.substring(2, 4)}.${result.substring(4)}',
              ));
            }
          }
        }
      }
    }
  }
  hits.sort((a, b) => a.$1.compareTo(b.$1));
  final rows = <(int, int, int, String)>[];
  for (final hit in hits) {
    if (rows.any(
      (e) => (e.$2 - hit.$2).abs() < 12 && (e.$3 - hit.$3).abs() < 8,
    )) {
      continue;
    }
    rows.add(hit);
  }
  rows.sort((a, b) => a.$3.compareTo(b.$3));
  return rows.take(4).map((e) => e.$4).toSet().toList();
}

int _count(int bits) {
  int c = 0;
  while (bits != 0) {
    bits &= bits - 1;
    c++;
  }
  return c;
}

final _masks = [
  for (final digit in _digits) [for (final s in digit) int.parse(s, radix: 8)],
];
