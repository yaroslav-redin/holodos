import 'kitchen_art.dart';
import 'icon_catalog.dart';
import 'extra_art.dart';
import 'package:flutter/material.dart';

const cream = Color(0xfff6f8f7),
    ink = Color(0xff172c30),
    green = Color(0xff286348),
    red = Color(0xffba4237);

Widget sprite(String name, [double size = 48]) => CustomPaint(
  size: Size.square(size),
  painter: FoodArt(
    name.startsWith('@')
        ? name
        : foodIcon(name).toLowerCase().replaceAll('ё', 'е'),
  ),
);

class FoodArt extends CustomPainter {
  final String name;
  FoodArt(this.name);
  @override
  bool shouldRepaint(FoodArt old) => name != old.name;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 64);
    const white = Colors.white,
        leaf = Color(0xff538456),
        gold = Color(0xffeaaa3f),
        orange = Color(0xffee772f),
        berry = Color(0xffc74a36),
        blue = Color(0xff5089ac),
        brown = Color(0xff975e42),
        milk = Color(0xfffefaf0);
    bool isA(String words) => RegExp(words).hasMatch(name);
    Paint p(Color color) => Paint()..color = color;
    void oval(double x, double y, double w, double h, Color color) =>
        fruit(c, x, y, w, h, color);
    void box(double x, double y, double w, double h, double r, Color color) =>
        carton(c, x, y, w, h, r, color);
    void stroke(Path path, double w, Color color) => c.drawPath(
      path,
      p(color)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w,
    );
    void sprig() {
      stroke(
        Path()
          ..moveTo(30, 21)
          ..quadraticBezierTo(29, 12, 35, 6),
        3,
        brown,
      );
      c.drawPath(
        Path()
          ..moveTo(32, 16)
          ..quadraticBezierTo(34, 3, 50, 6)
          ..quadraticBezierTo(46, 19, 32, 16),
        p(leaf),
      );
    }

    oval(32, 56, 43, 6, const Color(0x16122529));
    if (pack(c, name)) return;
    if (paintExtra(c, name)) return;
    if (name.startsWith('@')) {
      oval(24, 56, 17, 6, gold);
      oval(43, 56, 17, 6, gold);
      oval(30, 35, 38, 44, ink);
      oval(36, 38, 25, 32, milk);
      oval(35, 19, 32, 31, ink);
      oval(40, 23, 22, 21, milk);
      oval(20, 40, 11, 23, const Color(0xff354c50));
      c.drawPath(
        Path()
          ..moveTo(41, 24)
          ..lineTo(59, 28)
          ..lineTo(42, 31)
          ..close(),
        p(gold),
      );
      if (name == '@sad') {
        stroke(
          Path()
            ..moveTo(33, 22)
            ..lineTo(40, 19),
          2,
          ink,
        );
        oval(36, 27, 3, 6, blue);
      } else {
        oval(38, 20, 4, 5, ink);
      }
      return;
    }
    const tan = Color(0xffe6bc7e),
        purple = Color(0xff76438e),
        pink = Color(0xffff959b),
        ivory = Color(0xfff1e4c9),
        dark = Color(0xff604032);
    void line(
      double x,
      double y,
      double a,
      double b,
      double width,
      Color color,
    ) => stroke(
      Path()
        ..moveTo(x, y)
        ..lineTo(a, b),
      width,
      color,
    );
    void shape(Color color, List<double> pts) {
      final path = Path()..moveTo(pts.first, pts[1]);
      for (int i = 2; i < pts.length; i += 2) {
        path.lineTo(pts[i], pts[i + 1]);
      }
      c.drawPath(path..close(), p(color));
    }

    void jar(Color body, Color cap, Color label) {
      box(13, 15, 38, 41, 10, body);
      box(14, 9, 36, 9, 3, cap);
      box(13, 28, 38, 19, 3, label);
      box(18, 19, 4, 30, 2, white.withAlpha(95));
    }

    void bowl(Color a) {
      c.drawPath(
        Path()
          ..moveTo(6, 30)
          ..quadraticBezierTo(10, 66, 45, 54)
          ..quadraticBezierTo(55, 51, 58, 30),
        p(a),
      );
      oval(32, 30, 52, 16, white);
    }

    if (name == 'растительное масло') {
      box(25, 9, 14, 16, 3, gold);
      box(23, 5, 18, 8, 2, green);
      box(15, 20, 34, 37, 8, const Color(0xffffce46));
      box(15, 28, 34, 21, 2, milk);
      for (final (x, y) in [
        (32, 32),
        (32, 44),
        (26, 38),
        (38, 38),
        (28, 34),
        (36, 34),
        (28, 42),
        (36, 42),
      ]) {
        oval(x.toDouble(), y.toDouble(), 6, 6, gold);
      }
      oval(32, 38, 9, 9, brown);
      box(19, 22, 4, 30, 2, white.withAlpha(115));
      box(20, 51, 24, 2, 1, orange.withAlpha(95));
    } else if (name == 'сливочное масло') {
      box(4, 38, 56, 14, 6, blue);
      box(7, 35, 50, 12, 4, milk);
      box(11, 21, 42, 20, 4, gold);
      box(11, 17, 42, 15, 4, const Color(0xffffdf7b));
      line(20, 18, 20, 39, 2, orange);
    } else if (isA('майонез|горчица|кетчуп')) {
      final a = isA('май')
          ? ivory
          : isA('горч')
          ? gold
          : berry;
      shape(a, [28, 6, 36, 6, 39, 19, 25, 19]);
      box(18, 18, 28, 39, 9, a);
      box(23, 13, 18, 7, 2, green);
      box(18, 30, 28, 17, 3, white);
      oval(32, 38, 11, 11, a);
      box(22, 21, 3, 30, 2, white.withAlpha(90));
    } else if (isA('мед|варенье|оливки|сметана')) {
      final a = isA('мед')
          ? gold
          : isA('вар')
          ? berry
          : isA('олив')
          ? green
          : ivory;
      jar(a, isA('смет') ? blue : brown, milk);
      if (isA('олив')) {
        oval(28, 36, 10, 12, green);
        oval(37, 39, 10, 12, leaf);
      } else if (isA('смет')) {
        oval(32, 37, 13, 13, blue);
      } else if (isA('вар')) {
        oval(32, 39, 13, 12, berry);
        oval(36, 32, 8, 5, leaf);
      } else {
        shape(orange, [32, 30, 40, 36, 36, 44, 28, 44, 24, 36]);
      }
    } else if (isA('кофе|чай')) {
      final a = isA('чай') ? leaf : brown;
      oval(49, 34, 23, 23, a);
      oval(49, 34, 14, 14, cream);
      box(8, 21, 39, 33, 12, a);
      oval(27.5, 22, 39, 12, white);
      oval(27.5, 22, 32, 8, a == leaf ? orange : dark);
      for (final x in [21.0, 33.0]) {
        stroke(
          Path()
            ..moveTo(x, 12)
            ..quadraticBezierTo(x - 6, 9, x, 4),
          3,
          const Color(0xffa4b9bd),
        );
      }
      if (a == leaf) {
        line(33, 22, 33, 35, 2, ivory);
        box(28, 34, 10, 10, 2, milk);
      }
    } else if (name == 'шоколад') {
      box(13, 7, 38, 50, 4, dark);
      for (final x in [16.0, 33.0]) {
        for (final y in [10.0, 25.0]) {
          box(x, y, 15, 13, 2, brown);
        }
      }
      shape(berry, [13, 28, 51, 41, 51, 57, 13, 57]);
      line(14, 29, 50, 42, 4, ivory);
    } else if (name == 'печенье') {
      oval(32, 33, 49, 49, brown);
      oval(32, 30, 48, 46, tan);
      for (final (x, y) in [
        (19, 23),
        (34, 16),
        (44, 27),
        (29, 32),
        (21, 42),
        (39, 43),
      ]) {
        oval(x.toDouble(), y.toDouble(), 7, 7, dark);
      }
    } else if (name == 'конфеты') {
      shape(pink, [3, 15, 32, 32, 3, 48, 8, 32]);
      shape(pink, [61, 15, 32, 32, 61, 48, 56, 32]);
      oval(32, 32, 35, 35, berry);
      line(22, 43, 33, 18, 5, white);
      line(33, 46, 43, 22, 5, gold);
    } else if (name == 'торт') {
      box(8, 25, 48, 30, 5, brown);
      box(8, 35, 48, 6, 1, pink);
      box(8, 19, 48, 12, 5, ivory);
      oval(33, 15, 15, 15, berry);
      line(34, 12, 38, 5, 3, green);
    } else if (name == 'мороженое') {
      shape(tan, [15, 29, 49, 29, 32, 59]);
      line(23, 35, 38, 46, 2, brown);
      oval(32, 24, 36, 33, pink);
      oval(32, 12, 19, 14, ivory);
    } else if (name == 'пицца') {
      shape(gold, [5, 17, 58, 17, 32, 58]);
      stroke(
        Path()
          ..moveTo(7, 17)
          ..quadraticBezierTo(32, 7, 56, 17),
        9,
        brown,
      );
      oval(22, 24, 10, 10, berry);
      oval(40, 25, 10, 10, berry);
      oval(32, 40, 10, 10, berry);
    } else if (name == 'бургер') {
      box(7, 38, 50, 17, 8, orange);
      box(5, 32, 54, 13, 6, dark);
      shape(gold, [6, 31, 57, 31, 41, 43]);
      box(6, 25, 52, 9, 4, leaf);
      oval(32, 21, 49, 25, tan);
      box(7, 19, 50, 10, 4, tan);
      oval(22, 17, 5, 3, milk);
      oval(35, 13, 5, 3, milk);
    } else if (name == 'суши') {
      box(10, 21, 44, 33, 9, ink);
      oval(32, 22, 44, 29, green);
      oval(32, 22, 37, 22, milk);
      oval(29, 22, 16, 13, orange);
      oval(39, 23, 8, 10, leaf);
    } else if (name == 'пельмени') {
      for (final (x, y) in [(24.0, 24.0), (40.0, 40.0)]) {
        oval(x, y, 37, 28, tan);
        oval(x, y - 2, 35, 26, ivory);
        oval(x, y + 2, 17, 10, tan);
        stroke(
          Path()
            ..moveTo(x - 13, y + 1)
            ..quadraticBezierTo(x, y - 19, x + 13, y + 1),
          5,
          milk,
        );
      }
    } else if (isA('суп|салат')) {
      if (name == 'суп') {
        line(39, 32, 54, 8, 6, const Color(0xff95b1bb));
        bowl(blue);
        oval(32, 30, 44, 12, orange);
        oval(22, 29, 8, 5, leaf);
        oval(35, 31, 7, 5, milk);
      } else {
        bowl(green);
        oval(18, 24, 21, 21, leaf);
        oval(34, 20, 22, 24, green);
        oval(46, 27, 19, 19, leaf);
        oval(30, 30, 13, 13, berry);
      }
    } else if (name == 'чипсы') {
      box(11, 7, 42, 50, 4, orange);
      box(10, 8, 44, 5, 2, berry);
      box(10, 51, 44, 5, 2, berry);
      oval(28, 29, 23, 20, gold);
      oval(36, 36, 22, 19, ivory);
    } else if (name == 'макароны') {
      for (int i = 0; i < 6; i++) {
        line(21.0 + i * 4, 50, 11.0 + i * 8, 6 + i % 3 * 3.0, 4, gold);
      }
      box(16, 25, 32, 32, 4, berry);
      box(21, 32, 22, 14, 4, ivory);
    } else if (name == 'мука') {
      box(11, 17, 42, 40, 10, ivory);
      box(15, 9, 34, 11, 3, tan);
      line(32, 48, 32, 24, 2, brown);
      for (final y in [27.0, 34.0, 41.0]) {
        line(26, y, 32, y + 4, 4, gold);
        line(38, y, 32, y + 4, 4, gold);
      }
    } else if (name == 'сахар') {
      for (final (x, y) in [(10.0, 34.0), (33.0, 34.0), (22.0, 14.0)]) {
        box(x, y, 21, 20, 3, const Color(0xffb7d7e3));
        box(x, y, 17, 16, 3, white);
        line(x + 1, y, x + 16, y, 2, const Color(0xffd0e7f2));
      }
    } else if (name == 'соль' || name == 'перец молотый') {
      box(17, 15, 30, 41, 7, const Color(0xffacc6cd));
      box(20, 26, 24, 27, 5, name == 'соль' ? white : brown);
      box(18, 9, 28, 12, 5, ink);
      for (final x in [25.0, 32.0, 39.0]) {
        oval(x, 14, 3, 3, white);
      }
    } else if (isA('рис|гречка|овсянка|орехи|фасоль')) {
      final a = name == 'рис'
          ? white
          : name == 'гречка'
          ? brown
          : name == 'овсянка'
          ? tan
          : name == 'орехи'
          ? orange
          : const Color(0xffac4242);
      bowl(
        name == 'рис'
            ? blue
            : name == 'гречка'
            ? green
            : name == 'фасоль'
            ? gold
            : name == 'орехи'
            ? dark
            : berry,
      );
      oval(32, 26, 45, 20, a);
      for (int i = 0; i < 8; i++) {
        oval(
          16.0 + i % 4 * 10 + i ~/ 4 * 3,
          22.0 + i ~/ 4 * 8 + i % 2 * 2,
          name == 'рис' ? 4 : 8,
          6,
          Color.lerp(a, ink, i % 3 * .1 + .08)!,
        );
      }
    } else if (name == 'консервы') {
      jar(const Color(0xffacc1c5), ink, blue);
      oval(32, 11, 36, 9, const Color(0xffd6e3e7));
      oval(32, 11, 12, 4, ink);
      oval(30, 37, 18, 10, white);
      shape(white, [36, 37, 44, 31, 44, 43]);
    } else if (name == 'круассан') {
      stroke(
        Path()
          ..moveTo(7, 44)
          ..cubicTo(16, 6, 48, 6, 57, 44),
        10,
        orange,
      );
      box(15, 15, 34, 22, 10, gold);
      box(23, 10, 18, 24, 7, tan);
    } else if (name == 'сосиски') {
      for (final x in [18.0, 35.0]) {
        stroke(
          Path()
            ..moveTo(x, 49)
            ..quadraticBezierTo(x + 12, 32, x, 14),
          14,
          Color.lerp(pink, brown, .5)!,
        );
        line(x, 13, x, 6, 3, brown);
      }
    } else if (name == 'колбаса') {
      box(7, 17, 50, 31, 15, brown);
      oval(42, 32, 31, 32, berry);
      oval(38, 25, 5, 5, milk);
      oval(48, 31, 6, 6, milk);
      oval(37, 39, 7, 7, pink);
    } else if (name == 'бекон') {
      for (final y in [22.0, 41.0]) {
        final path = Path()
          ..moveTo(9, y)
          ..cubicTo(24, y - 12, 32, y + 12, 55, y - 2);
        stroke(path, 15, berry);
        stroke(path, 4, ivory);
      }
    } else if (name == 'креветки') {
      stroke(
        Path()
          ..moveTo(48, 26)
          ..cubicTo(25, -3, 2, 43, 33, 49),
        16,
        orange,
      );
      oval(46, 23, 22, 22, pink);
      oval(48, 21, 5, 5, ink);
      shape(berry, [30, 49, 47, 37, 48, 56]);
      line(11, 30, 26, 34, 3, milk);
    } else if (isA('газировка|энергетик|пиво')) {
      final a = name == 'пиво'
          ? gold
          : name == 'газировка'
          ? berry
          : ink;
      box(16, 7, 32, 50, 7, a);
      box(17, 6, 30, 5, 2, const Color(0xffa4bcc4));
      box(17, 53, 30, 4, 2, const Color(0xffa4bcc4));
      if (name == 'энергетик') {
        shape(leaf, [34, 13, 22, 35, 32, 35, 28, 49, 43, 26, 33, 26]);
      } else if (name == 'пиво') {
        box(16, 12, 32, 12, 3, white);
        oval(32, 34, 18, 18, brown);
      } else {
        stroke(
          Path()
            ..moveTo(17, 36)
            ..cubicTo(28, 21, 38, 44, 47, 26),
          5,
          white,
        );
      }
    } else if (name == 'вино') {
      box(24, 5, 15, 20, 3, green);
      box(18, 21, 27, 36, 6, green);
      box(24, 5, 15, 7, 2, purple);
      box(18, 32, 27, 17, 0, ivory);
      oval(32, 40, 9, 10, purple);
    } else if (name == 'сливки') {
      box(15, 17, 34, 39, 6, ivory);
      box(21, 9, 22, 10, 3, purple);
      box(15, 29, 34, 18, 2, purple);
      oval(32, 38, 16, 10, white);
    } else if (name == 'творог') {
      bowl(blue);
      for (final (x, y) in [
        (16.0, 25.0),
        (24.0, 18.0),
        (32.0, 24.0),
        (39.0, 17.0),
        (47.0, 26.0),
      ]) {
        oval(x, y, 16, 17, milk);
      }
      oval(33, 14, 9, 9, berry);
    } else if (isA('помидор|перец')) {
      if (name == 'помидор') {
        oval(32, 35, 52, 40, berry);
        shape(green, [
          32,
          18,
          15,
          14,
          26,
          21,
          22,
          28,
          32,
          23,
          44,
          28,
          39,
          20,
          51,
          14,
        ]);
      } else {
        oval(20, 35, 22, 38, berry);
        oval(44, 35, 22, 38, berry);
        oval(32, 36, 22, 41, orange);
      }
      line(32, 19, 36, 9, 5, green);
      oval(17, 31, 5, 11, white.withAlpha(135));
    } else if (name == 'грибы') {
      box(22, 25, 20, 31, 8, ivory);
      oval(32, 28, 49, 14, tan);
      c.drawPath(
        Path()
          ..moveTo(7, 28)
          ..cubicTo(10, -1, 54, -1, 57, 28)
          ..close(),
        p(brown),
      );
      oval(23, 17, 10, 5, tan);
    } else if (isA('лук|чеснок|свекла')) {
      final a = name == 'лук'
          ? tan
          : name == 'чеснок'
          ? ivory
          : const Color(0xffa52f60);
      line(32, 24, 25, 7, 6, leaf);
      line(32, 24, 40, 9, 7, green);
      oval(32, 35, 42, 38, a);
      shape(a, [26, 48, 32, 60, 37, 48]);
      stroke(
        Path()
          ..moveTo(30, 18)
          ..quadraticBezierTo(10, 32, 28, 51),
        3,
        white.withAlpha(120),
      );
      if (name == 'чеснок') {
        oval(33, 37, 15, 35, milk);
        oval(46, 36, 12, 28, milk);
      }
    } else if (name == 'кукуруза') {
      box(19, 5, 26, 51, 13, gold);
      for (int i = 0; i < 5; i++) {
        line(21, 14.0 + i * 7, 43, 14.0 + i * 7, 2, orange);
      }
      line(32, 8, 32, 46, 2, orange);
      shape(leaf, [9, 21, 34, 52, 52, 24, 44, 54, 24, 58]);
    } else if (name == 'капуста') {
      oval(32, 32, 48, 47, leaf);
      oval(34, 28, 33, 39, const Color(0xffabd97e));
      c.drawPath(
        Path()
          ..moveTo(7, 29)
          ..quadraticBezierTo(38, 34, 43, 55)
          ..quadraticBezierTo(13, 60, 7, 29),
        p(green),
      );
    } else if (name == 'баклажан') {
      stroke(
        Path()
          ..moveTo(21, 44)
          ..quadraticBezierTo(41, 42, 42, 16),
        21,
        purple,
      );
      oval(22, 42, 30, 27, purple);
      shape(leaf, [31, 19, 41, 7, 55, 14, 48, 25, 40, 17]);
      line(43, 15, 49, 6, 4, green);
    } else if (name == 'авокадо' || name == 'киви') {
      oval(32, 34, 40, 47, name == 'киви' ? brown : green);
      oval(32, 34, 33, 40, const Color(0xffb3d959));
      oval(32, 38, 20, 20, name == 'киви' ? milk : brown);
      if (name == 'киви') {
        for (final x in [21.0, 43.0]) {
          for (final y in [27.0, 35.0, 43.0]) {
            oval(x, y, 3, 3, ink);
          }
        }
      }
    } else if (name == 'груша') {
      sprig();
      oval(32, 28, 24, 32, leaf);
      oval(32, 40, 39, 33, leaf);
      oval(22, 39, 5, 12, white.withAlpha(110));
    } else if (name == 'клубника') {
      c.drawPath(
        Path()
          ..moveTo(32, 57)
          ..cubicTo(-32, -2, 96, -2, 32, 57),
        p(berry),
      );
      shape(leaf, [12, 12, 27, 14, 32, 6, 36, 14, 53, 12, 32, 24]);
      for (int i = 0; i < 6; i++) {
        oval(21.0 + i % 3 * 9 + i ~/ 3 * 3, 27.0 + i ~/ 3 * 10, 3, 5, ivory);
      }
    } else if (name == 'вишня') {
      line(18, 41, 36, 10, 3, green);
      line(36, 10, 44, 39, 3, green);
      oval(18, 42, 24, 24, berry);
      oval(44, 42, 25, 25, red);
      oval(26, 11, 20, 9, leaf);
    } else if (name == 'арбуз') {
      c.drawPath(
        Path()
          ..moveTo(4, 18)
          ..cubicTo(6, 66, 58, 66, 60, 18)
          ..close(),
        p(green),
      );
      c.drawPath(
        Path()
          ..moveTo(9, 18)
          ..cubicTo(11, 56, 53, 56, 55, 18)
          ..close(),
        p(berry),
      );
      for (final x in [21.0, 32.0, 43.0]) {
        oval(x, 27, 3, 6, ink);
      }
    } else if (name == 'сыр') {
      c.drawPath(
        Path()
          ..moveTo(6, 29)
          ..lineTo(42, 10)
          ..quadraticBezierTo(56, 15, 58, 27)
          ..lineTo(58, 47)
          ..lineTo(6, 52)
          ..close(),
        p(gold),
      );
      c.drawPath(
        Path()
          ..moveTo(6, 29)
          ..lineTo(42, 10)
          ..quadraticBezierTo(56, 15, 58, 27)
          ..close(),
        p(const Color(0xffffdc72)),
      );
      oval(19, 41, 9, 9, orange);
      oval(44, 36, 12, 12, orange);
      oval(34, 21, 8, 4, gold);
    } else if (isA('банан')) {
      c.drawPath(
        Path()
          ..moveTo(7, 39)
          ..quadraticBezierTo(42, 48, 48, 10)
          ..lineTo(54, 10)
          ..cubicTo(64, 43, 30, 68, 7, 43)
          ..close(),
        p(gold),
      );
      stroke(
        Path()
          ..moveTo(13, 43)
          ..quadraticBezierTo(44, 54, 51, 19),
        4,
        const Color(0xffffdf69),
      );
      box(48, 6, 7, 7, 2, brown);
    } else if (isA('хлеб|батон|бул|багет|тост')) {
      c.save();
      c.translate(32, 32);
      c.rotate(-.53);
      oval(0, 0, 60, 34, brown);
      oval(0, -3, 58, 31, const Color(0xffd99549));
      for (final x in [-12.0, 0.0, 12.0]) {
        stroke(
          Path()
            ..moveTo(x, -15)
            ..lineTo(x + 4, -5),
          4,
          const Color(0xfff7ce8c),
        );
      }
      c.restore();
    } else if (isA('яй|яиц')) {
      for (final x in [23.0, 41.0]) {
        c.drawPath(
          Path()
            ..moveTo(x, 10)
            ..cubicTo(x - 15, 10, x - 25, 54, x, 54)
            ..cubicTo(x + 25, 54, x + 15, 10, x, 10),
          p(x == 23 ? brown : const Color(0xffffd6a5)),
        );
        oval(x - 5, 24, 5, 10, white.withAlpha(115));
      }
    } else if (isA('рыб|лосос|тун|сельд|форел|треск|скумбр')) {
      c.drawPath(
        Path()
          ..moveTo(41, 32)
          ..lineTo(59, 17)
          ..lineTo(59, 47)
          ..close(),
        p(green),
      );
      oval(26, 32, 45, 29, blue);
      oval(25, 39, 37, 12, white.withAlpha(100));
      oval(15, 28, 6, 6, ink);
      oval(32, 34, 11, 7, green);
    } else if (isA('куриц|филе|бедро|голен')) {
      stroke(
        Path()
          ..moveTo(32, 30)
          ..lineTo(52, 50),
        11,
        const Color(0xffe6d9bb),
      );
      oval(23, 24, 37, 36, brown);
      oval(30, 30, 34, 28, brown);
      oval(19, 18, 14, 9, orange);
    } else if (isA('мяс|говя|фарш|свин|стейк|колбас|сосиск')) {
      oval(32, 32, 55, 40, const Color(0xffbd5452));
      oval(32, 29, 52, 36, const Color(0xffff9883));
      oval(21, 27, 13, 13, milk);
      oval(21, 27, 7, 7, brown);
      stroke(
        Path()
          ..moveTo(34, 15)
          ..quadraticBezierTo(28, 30, 47, 38),
        3,
        milk,
      );
    } else if (name == 'морковь' || name == 'огурец') {
      final carrot = isA('морков');
      c.save();
      c.translate(32, 32);
      c.rotate(.7);
      box(-3, -32, 6, 20, 3, green);
      box(-9, -29, 6, 18, 3, leaf);
      c.drawPath(
        Path()
          ..moveTo(-13, -12)
          ..quadraticBezierTo(0, -25, 13, -12)
          ..quadraticBezierTo(carrot ? 6 : 14, 28, 0, 30)
          ..quadraticBezierTo(carrot ? -6 : -14, 28, -13, -12),
        p(carrot ? orange : leaf),
      );
      box(-7, -11, 5, 19, 2, white.withAlpha(95));
      c.restore();
    } else if (isA('виноград|ягод|черник|голубик|брокколи')) {
      sprig();
      for (int i = 0; i < 3; i++) {
        for (int j = 0; j < 3 - i; j++) {
          oval(
            16.0 + 8 * i + 16 * j,
            23.0 + 13 * i,
            19,
            19,
            isA('брок')
                ? leaf
                : Color.lerp(const Color(0xff6153ac), blue, j * .23)!,
          );
        }
      }
    } else if (isA(
      'яблок|помид|томат|перец|слив|лук|апель|лимон|мандар|груш|персик|карто|авокад|киви|клубник',
    )) {
      final a = isA('слив')
          ? const Color(0xff956ab2)
          : isA('апель|мандар|персик')
          ? orange
          : isA('лимон|лук')
          ? gold
          : isA('груш|авокад|киви')
          ? leaf
          : isA('карто')
          ? const Color(0xffcb955c)
          : berry;
      oval(32, 36, 45, 42, a);
      oval(28, 33, 36, 36, white.withAlpha(31));
      oval(21, 27, 6, 10, white.withAlpha(150));
      if (!isA('карто')) sprig();
    } else if (name == 'йогурт') {
      box(12, 18, 40, 36, 10, milk);
      box(12, 27, 40, 18, 2, berry);
      box(7, 13, 50, 8, 4, const Color(0xffd44260));
      oval(32, 35, 12, 12, white);
    } else if (isA('молок|кефир|сливк|ряжен')) {
      final a = isA('молок') ? blue : leaf;
      box(16, 6, 30, 9, 3, a);
      c.drawPath(
        Path()
          ..moveTo(16, 12)
          ..lineTo(46, 12)
          ..lineTo(52, 22)
          ..lineTo(52, 54)
          ..lineTo(12, 54)
          ..lineTo(12, 22)
          ..close(),
        p(white),
      );
      box(12, 24, 40, 24, 0, a);
      c.drawPath(
        Path()
          ..moveTo(42, 12)
          ..lineTo(52, 22)
          ..lineTo(52, 54)
          ..lineTo(40, 54)
          ..lineTo(40, 22)
          ..close(),
        p(ink.withAlpha(44)),
      );
      c.drawPath(
        Path()
          ..moveTo(26, 28)
          ..cubicTo(24, 33, 13, 43, 26, 44)
          ..cubicTo(39, 43, 28, 33, 26, 28),
        p(white),
      );
    } else if (isA(
      'вода|сок|кола|пив|вино|монстр|monster|напит|лимонад|соус|кетчуп',
    )) {
      final a = isA('вода')
          ? blue
          : isA('сок')
          ? orange
          : isA('кетчуп|соус')
          ? berry
          : green;
      box(24, 9, 16, 19, 5, a);
      box(16, 19, 32, 38, 10, a);
      box(23, 5, 18, 7, 2, ink);
      box(16, 29, 32, 16, 1, milk);
      oval(32, 37, 12, 12, a);
      box(21, 22, 4, 29, 2, white.withAlpha(90));
    } else {
      box(11, 13, 42, 42, 11, const Color(0xffc7dad5));
      box(8, 10, 48, 10, 5, green);
      box(15, 26, 34, 18, 4, white);
      stroke(
        Path()
          ..moveTo(23, 35)
          ..lineTo(41, 35),
        3,
        green,
      );
    }
  }
}

Future<String?> pickFoodIcon(
  BuildContext context,
  String name,
  String? chosen,
) {
  String query = '';
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: FractionallySizedBox(
        heightFactor: .89,
        child: StatefulBuilder(
          builder: (c, set) {
            final hits = foods.keys
                .where(
                  (k) =>
                      normal(k).contains(query) ||
                      foods[k]!.contains(query) ||
                      query.isNotEmpty &&
                          foodIcon(query) == k &&
                          k != 'Упаковка',
                )
                .toList();
            return Column(
              children: [
                Visibility(
                  visible: MediaQuery.viewInsetsOf(c).bottom == 0,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Иконка товара',
                      style: Theme.of(c).textTheme.titleLarge,
                    ),
                  ),
                ),
                Padding(
                  key: const ValueKey('food-icon-search'),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Поиск иконки',
                    ),
                    onChanged: (v) => set(() => query = normal(v)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Material(
                    color: Theme.of(
                      c,
                    ).colorScheme.primaryContainer.withAlpha(130),
                    borderRadius: BorderRadius.circular(18),
                    child: ListTile(
                      leading: sprite(name, 40),
                      title: Text('Авто · ${foodIcon(name)}'),
                      trailing: chosen == null
                          ? Icon(
                              Icons.check,
                              color: Theme.of(c).colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.pop(c, ''),
                    ),
                  ),
                ),
                Expanded(
                  child: hits.isEmpty
                      ? const Center(child: Text('Попробуйте другое название'))
                      : GridView.builder(
                          key: ValueKey(query),
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          gridDelegate:
                              SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 128,
                                mainAxisExtent:
                                    64 +
                                    44 * MediaQuery.textScalerOf(c).scale(1),
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 6,
                              ),
                          itemCount: hits.length,
                          itemBuilder: (c, i) {
                            final key = hits[i];
                            return Material(
                              color: key == chosen
                                  ? Theme.of(c).colorScheme.primaryContainer
                                  : Theme.of(c).colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => Navigator.pop(c, key),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    sprite(key, 50),
                                    Flexible(
                                      child: Text(
                                        key,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
