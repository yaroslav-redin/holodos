import 'package:flutter/material.dart';
import 'icon_catalog.dart';

final _lookup = {for (final (i, k) in extraFoods.keys.indexed) normal(k): i};
const _tones = [
  Color(0xffffb02b),
  Color(0xffffbf43),
  Color(0xffe0c65c),
  Color(0xffb73759),
  Color(0xff956045),
  Color(0xff7dbc47),
  Color(0xffff816c),
  Color(0xffff9774),
  Color(0xffffad4c),
  Color(0xfff68738),
  Color(0xff764672),
  Color(0xffe63d61),
  Color(0xff5155a4),
  Color(0xff523563),
  Color(0xffbc2450),
  Color(0xff9b543a),
  Color(0xfff68a28),
  Color(0xff8bb855),
  Color(0xffe73b35),
  Color(0xffdc3963),
  Color(0xff559743),
  Color(0xff429657),
  Color(0xff60b943),
  Color(0xfffff1d2),
  Color(0xff297d52),
  Color(0xff49a45c),
  Color(0xffd79860),
  Color(0xffac504e),
  Color(0xffef80a0),
  Color(0xff82503d),
  Color(0xffeca64b),
  Color(0xffdb9447),
  Color(0xffd48b40),
  Color(0xffb86a2f),
  Color(0xffce7046),
  Color(0xffbc89dc),
  Color(0xff7c493b),
  Color(0xfff9aac2),
  Color(0xffefb52a),
  Color(0xffcfa875),
  Color(0xffda963b),
  Color(0xffd86831),
  Color(0xffd7aa69),
  Color(0xffefe4c7),
  Color(0xffb97651),
  Color(0xff364745),
  Color(0xff71436c),
  Color(0xffbf7741),
  Color(0xff865343),
  Color(0xffb27c51),
  Color(0xfff4d94c),
  Color(0xff7a4629),
  Color(0xffc9e8ea),
  Color(0xffdfae80),
  Color(0xffd26292),
  Color(0xffb92557),
  Color(0xff226652),
  Color(0xff6bcadd),
  Color(0xffffaa18),
  Color(0xffb53927),
  Color(0xffebb472),
  Color(0xfff8c13d),
  Color(0xffce8a4c),
  Color(0xffdc493d),
  Color(0xffb32d46),
  Color(0xffefa847),
  Color(0xffe8b866),
  Color(0xffe83f39),
  Color(0xff285c4b),
  Color(0xffe3c28d),
  Color(0xffa15237),
  Color(0xffed5d32),
  Color(0xffe65b47),
  Color(0xff345467),
  Color(0xffe58c93),
  Color(0xffff866b),
  Color(0xffad3d35),
  Color(0xff885032),
  Color(0xffe27786),
  Color(0xfff9f0d7),
  Color(0xffe6ba58),
  Color(0xff704435),
];

bool paintExtra(Canvas c, String name) {
  final id = _lookup[name];
  if (id == null) return false;
  final a = _tones[id],
      b = Color.lerp(a, Colors.black, .24)!,
      light = Color.lerp(a, Colors.white, .36)!;
  const leaf = Color(0xff409956),
      gold = Color(0xffffb732),
      red = Color(0xffe95342),
      milk = Color(0xfffff5df),
      brown = Color(0xff89462e),
      ink = Color(0xff293a41),
      white = Colors.white,
      blue = Color(0xff7ac4dd);
  void o(double x, double y, double w, double h, Color color) => c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: w, height: h),
    Paint()..color = color,
  );
  void r(double x, double y, double w, double h, double radius, Color color) =>
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        Paint()..color = color,
      );
  void l(double x, double y, double x2, double y2, double width, Color color) =>
      c.drawLine(
        Offset(x, y),
        Offset(x2, y2),
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
  void shape(Color color, List<double> xy) {
    final p = Path()..moveTo(xy[0], xy[1]);
    for (int i = 2; i < xy.length; i += 2) {
      p.lineTo(xy[i], xy[i + 1]);
    }
    c.drawPath(p..close(), Paint()..color = color);
  }

  void curve(
    double x,
    double y,
    double m,
    double n,
    double e,
    double f,
    double width,
    Color color,
  ) => c.drawPath(
    Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(m, n, e, f),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color,
  );
  void bowl(Color color) {
    c.drawPath(
      Path()
        ..moveTo(6, 30)
        ..cubicTo(6, 65, 58, 65, 58, 30)
        ..close(),
      Paint()..color = color,
    );
    o(32, 29, 52, 16, milk);
    o(32, 29, 46, 12, a);
  }

  void sprouts() {
    l(32, 20, 20, 9, 7, leaf);
    l(32, 20, 33, 5, 7, leaf);
    l(32, 20, 44, 9, 7, leaf);
  }

  void flecks(Color color) {
    for (final (x, y) in [
      (19.0, 28.0),
      (29.0, 35.0),
      (36.0, 23.0),
      (44.0, 34.0),
      (24.0, 19.0),
    ]) {
      o(x, y, 4, 4, color);
    }
  }

  if (id < 16) {
    switch (id) {
      case 0:
        c.save();
        c.translate(32, 33);
        c.rotate(.65);
        o(0, 0, 36, 51, a);
        o(0, -13, 31, 25, red.withAlpha(160));
        o(-10, 6, 6, 17, light);
        c.restore();
        o(45, 10, 20, 8, leaf);
      case 1:
        sprouts();
        r(15, 17, 34, 41, 16, a);
        for (double y = 25; y < 47; y += 10) {
          l(20, y, 42, y + 6, 2, b);
          l(20, y + 6, 42, y, 2, b);
        }
      case 2:
        o(32, 34, 54, 39, a);
        for (final w in [18.0, 36.0]) {
          c.drawOval(
            Rect.fromCenter(center: const Offset(32, 34), width: w, height: 37),
            Paint()
              ..color = light
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      case 3:
        shape(b, [24, 22, 22, 5, 32, 12, 42, 5, 40, 22]);
        o(32, 35, 47, 45, a);
        o(21, 27, 6, 11, light);
      case 4:
        o(32, 33, 50, 48, b);
        o(32, 30, 46, 39, a);
        o(32, 30, 37, 30, white);
        o(32, 32, 23, 17, milk);
      case 5:
      case 6:
        o(32, 32, 51, 51, b);
        o(32, 32, 44, 44, milk);
        o(32, 32, 39, 39, a);
        for (int i = 0; i < 8; i++) {
          c.save();
          c.translate(32, 32);
          c.rotate(i * .7854);
          l(0, 0, 0, 19, 2, milk);
          c.restore();
        }
      case 7:
      case 8:
        o(32, 35, 46, 44, a);
        o(41, 12, 22, 10, leaf);
        if (id == 7) {
          curve(31, 16, 45, 33, 31, 53, 3, b);
        } else {
          o(32, 36, 17, 25, brown);
          o(30, 34, 6, 16, gold);
        }
      case 9:
        o(32, 35, 51, 39, a);
        shape(leaf, [
          10,
          13,
          26,
          15,
          32,
          5,
          39,
          15,
          54,
          13,
          37,
          24,
          31,
          32,
          26,
          23,
        ]);
      case 10:
        o(32, 36, 41, 41, a);
        shape(a, [24, 23, 33, 4, 42, 23]);
        o(32, 36, 31, 32, milk);
        o(32, 36, 25, 27, red);
        flecks(gold);
      case 11:
      case 12:
      case 13:
      case 14:
        sprouts();
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 3 - i; j++) {
            final x = 17.0 + i * 7 + j * 15, y = 23.0 + 12 * i;
            o(x, y, 18, 18, b);
            o(x, y - 2, 16, 16, a);
            if (id == 12) {
              o(x, y, 7, 6, ink);
            } else {
              o(x - 3, y - 5, 5, 4, light);
            }
          }
        }
      case 15:
        for (final (x, y) in [(22.0, 23.0), (44.0, 27.0), (28.0, 44.0)]) {
          o(x, y, 23, 31, a);
          curve(x, y - 10, x - 5, y, x, y + 10, 3, b);
        }
    }
  } else if (id < 28) {
    switch (id) {
      case 16:
        l(30, 19, 35, 7, 6, leaf);
        for (double x = 15; x <= 49; x += 17) {
          o(x, 35, 26, 40, b);
          o(x, 33, 22, 39, a);
        }
      case 17:
      case 27:
        l(17, 48, 46, 17, 24, b);
        l(16, 45, 45, 14, 20, a);
        l(16, 42, 40, 15, 4, light);
        if (id == 17) {
          l(46, 14, 53, 7, 7, leaf);
        } else {
          o(17, 45, 19, 19, gold);
        }
      case 18:
        curve(45, 19, 45, 42, 11, 52, 9, a);
        o(42, 25, 21, 24, a);
        l(45, 16, 50, 7, 6, leaf);
      case 19:
        sprouts();
        o(32, 37, 37, 37, milk);
        o(32, 31, 37, 30, a);
        curve(31, 52, 32, 58, 39, 59, 2, b);
      case 20:
      case 21:
      case 24:
      case 25:
        for (int j = 0; j < 3; j++) {
          final x = 14.0 + j * 17;
          l(29 + j * 3.0, 53, x, 14, 5, a);
          if (id == 21) {
            shape(b, [x - 5, 19, x, 4, x + 5, 19]);
          }
          if (id == 20) {
            l(29 + j * 3.0, 53, x * .25 + 24, 43, 6, milk);
          }
          if (id == 24) {
            for (double y = 11; y < 34; y += 7) {
              l(x - 7, y, x + 7, y + 6, 2, a);
            }
          }
          if (id == 25) {
            o(x, 20, 20, 29, a);
            l(x, 14, x, 32, 2, light);
          }
        }
      case 22:
        curve(10, 45, 42, 45, 54, 12, 13, b);
        for (int i = 0; i < 4; i++) {
          o(12.0 + i * 12, 39.0 - i * i * 2, 15, 15, a);
        }
      case 23:
        o(32, 39, 51, 32, leaf);
        for (final x in [17.0, 32.0, 47.0]) {
          o(x, 26, 22, 23, a);
        }
        o(32, 17, 23, 24, white);
      case 26:
        l(14, 47, 48, 18, 16, a);
        l(27, 34, 20, 15, 14, a);
        l(34, 30, 48, 41, 12, a);
        l(15, 46, 24, 38, 4, light);
    }
  } else if (id < 38) {
    switch (id) {
      case 28:
      case 33:
        o(32, 34, 53, 46, brown);
        o(32, 30, 51, 43, a);
        o(32, 31, 17, 16, const Color(0xfff6f8f7));
        for (final x in [16.0, 26.0, 38.0, 47.0]) {
          l(x, 17, x + 3, 20, 3, id == 28 ? gold : milk);
          l(x - 2, 40, x, 43, 3, milk);
        }
      case 29:
        shape(gold, [11, 29, 53, 29, 46, 56, 18, 56]);
        o(32, 25, 50, 23, a);
        o(32, 17, 32, 18, a);
        flecks(brown);
      case 30:
        for (double y = 45; y > 15; y -= 9) {
          o(32, y, 52, 19, brown);
          o(32, y - 4, 51, 19, a);
        }
        r(23, 9, 19, 10, 2, milk);
      case 31:
        r(8, 8, 48, 48, 7, a);
        for (double x = 12; x < 53; x += 11) {
          for (double y = 12; y < 53; y += 11) {
            r(x, y, 8, 8, 2, b);
          }
        }
      case 32:
        l(11, 51, 53, 13, 16, a);
        for (double x = 20; x < 51; x += 10) {
          l(x - 4, 59 - x, x + 2, 66 - x, 4, milk);
        }
      case 34:
        o(32, 37, 54, 37, brown);
        o(32, 30, 53, 35, gold);
        o(32, 30, 46, 28, a);
        for (double x = 16; x < 45; x += 10) {
          l(x, 20, x + 4, 41, 4, gold);
        }
      case 35:
        r(9, 14, 46, 37, 16, a);
        r(9, 29, 46, 9, 4, white);
        l(13, 25, 51, 25, 3, b);
      case 36:
        l(13, 43, 51, 22, 23, gold);
        l(12, 39, 50, 18, 15, a);
        l(13, 45, 51, 24, 4, milk);
      case 37:
        for (int i = 0; i < 4; i++) {
          o(32, 44.0 - i * 10, 50.0 - i * 9, 19, i.isEven ? a : light);
        }
    }
  } else if (id < 48) {
    r(11, 11, 42, 46, 8, a);
    r(11, 7, 42, 7, 3, b);
    r(11, 49, 42, 7, 3, b);
    o(32, 31, 34, 29, milk);
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 3; j++) {
        o(
          23 + j * 9.0,
          23 + i * 8.0,
          4.0 + id % 5,
          5.0 + id % 3,
          (i + j).isEven ? a : b,
        );
      }
    }
  } else if (id < 58) {
    if (id == 56) {
      r(26, 4, 12, 29, 4, b);
      r(19, 22, 26, 36, 8, a);
      r(25, 4, 14, 12, 3, gold);
      r(19, 33, 26, 13, 1, milk);
    } else if (id == 51 || id == 52 || id == 53 || id == 55) {
      r(23, 8, 18, 21, 4, a);
      r(14, 19, 36, 38, 11, a);
      r(22, 5, 20, 8, 3, b);
      r(14, 29, 36, 17, 1, milk);
      o(32, 37, 14, 13, id == 55 ? red : b);
      l(19, 24, 19, 49, 3, white.withAlpha(145));
    } else {
      l(32, 35, 44, 5, 4, red);
      shape(b, [10, 15, 54, 15, 46, 56, 18, 56]);
      shape(a, [13, 19, 51, 19, 43, 53, 21, 53]);
      o(32, 18, 44, 11, light);
      if (id == 50 || id == 57) {
        o(47, 17, 21, 21, gold);
        o(47, 17, 15, 15, milk);
      } else {
        o(32, 19, 30, 9, white);
        o(32, 19, 14, 6, a);
      }
      l(19, 26, 22, 46, 3, white.withAlpha(140));
    }
  } else if (id < 70) {
    switch (id) {
      case 58:
        o(32, 35, 56, 42, white);
        o(22, 24, 31, 33, milk);
        o(31, 31, 25, 25, a);
        o(26, 25, 8, 6, white);
      case 59:
        l(13, 45, 50, 18, 25, gold);
        l(12, 46, 51, 17, 13, a);
        curve(16, 44, 33, 26, 47, 21, 3, milk);
      case 60:
        shape(a, [10, 16, 53, 16, 43, 57, 20, 57]);
        o(32, 16, 44, 19, leaf);
        o(27, 16, 16, 14, red);
        shape(milk, [13, 23, 47, 46, 43, 57, 20, 57]);
      case 61:
        o(32, 32, 54, 30, leaf);
        flecks(red);
        c.drawPath(
          Path()
            ..moveTo(4, 44)
            ..cubicTo(4, 11, 60, 11, 60, 44)
            ..close(),
          Paint()..color = a,
        );
      case 62:
        for (final (i, col) in [a, leaf, red, milk].indexed) {
          shape(col, [7, 54 - i * 4.0, 49, 20 - i * 4.0, 57, 54 - i * 4.0]);
        }
      case 63:
      case 64:
      case 65:
        bowl(id == 63 ? ink : blue);
        if (id == 63) {
          l(35, 29, 50, 7, 3, brown);
          l(30, 30, 42, 5, 3, brown);
          o(23, 27, 14, 12, white);
          o(23, 27, 8, 7, gold);
        } else {
          flecks(id == 64 ? milk : brown);
        }
      case 66:
      case 69:
        for (final (x, y) in [(20.0, 24.0), (44.0, 25.0), (31.0, 43.0)]) {
          o(x, y, 29, 22, a);
          o(x, y - 3, 26, 19, id == 66 ? gold : milk);
          o(x, y - 4, 12, 10, id == 66 ? milk : b);
        }
      case 67:
        for (int i = 0; i < 6; i++) {
          l(19 + i * 5.0, 44, 11 + i * 8.0, 8 + i % 3 * 4.0, 6, gold);
        }
        shape(a, [8, 25, 56, 25, 50, 56, 14, 56]);
        o(32, 39, 17, 17, gold);
      case 68:
        for (final (x, y) in [(17.0, 34.0), (46.0, 34.0), (32.0, 22.0)]) {
          r(x - 13, y - 8, 26, 26, 6, a);
          o(x, y - 5, 26, 16, milk);
          o(x, y - 5, 14, 10, red);
        }
    }
  } else {
    switch (id) {
      case 70:
        l(7, 56, 56, 7, 4, brown);
        for (int i = 0; i < 4; i++) {
          r(7 + i * 11.0, 40 - i * 11.0, 17, 16, 4, i.isEven ? a : red);
        }
      case 71:
        bowl(ink);
        for (int i = 0; i < 3; i++) {
          for (int j = 0; j < 4; j++) {
            o(16 + j * 11.0, 16 + i * 7.0, 11, 10, (i + j).isEven ? red : a);
          }
        }
      case 72:
        for (final x in [11.0, 53.0]) {
          o(x, 17, 16, 18, a);
          l(x, 24, 31, 36, 5, a);
          l(32, 30, x, 48, 4, a);
        }
        o(32, 34, 41, 27, a);
        o(24, 28, 5, 6, ink);
        o(40, 28, 5, 6, ink);
      case 73:
        o(32, 32, 42, 53, a);
        o(32, 34, 33, 42, ink);
        o(32, 38, 22, 24, gold);
        l(23, 19, 18, 32, 3, blue);
      case 74:
        for (double x = 12; x < 58; x += 10) {
          curve(32, 32, x, 48, x, 55, 4, a);
        }
        o(32, 22, 29, 33, a);
        o(26, 29, 5, 5, ink);
        o(38, 29, 5, 5, ink);
      case 75:
      case 76:
      case 77:
        o(32, 34, 54, 39, b);
        o(32, 30, 53, 39, a);
        for (double x = 16; x < 44; x += 10) {
          curve(x, 17, x + 12, 29, x + 4, 44, 3, id == 75 ? milk : b);
        }
        if (id == 77) {
          flecks(gold);
        }
      case 78:
        for (int i = 0; i < 3; i++) {
          o(22 + i * 9.0, 24 + i * 8.0, 35, 32, b);
          o(22 + i * 9.0, 23 + i * 8.0, 32, 30, a);
        }
        o(37, 34, 7, 7, milk);
      case 79:
        o(32, 33, 54, 44, leaf);
        for (final (x, y) in [(19.0, 32.0), (34.0, 21.0), (43.0, 39.0)]) {
          o(x, y, 23, 23, a);
        }
      case 80:
        shape(a, [6, 37, 45, 10, 58, 22, 58, 48, 6, 53]);
        shape(gold, [6, 37, 58, 22, 58, 48, 6, 53]);
        l(48, 26, 48, 47, 4, b);
      case 81:
        r(6, 16, 52, 35, 8, a);
        r(36, 16, 22, 35, 8, b);
        r(40, 20, 14, 27, 6, milk);
        l(11, 23, 26, 23, 3, light);
    }
  }
  return true;
}
