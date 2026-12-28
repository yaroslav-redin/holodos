import 'package:flutter/material.dart';

// Small printed shapes with a fine contour and a shaded edge.
void printShape(Canvas c, Path shape, Color color) {
  final bounds = shape.getBounds();
  if (bounds.shortestSide < 7 || color.a < .9) {
    c.drawPath(shape, Paint()..color = color);
    return;
  }
  final base = Color.lerp(color, const Color(0xffad9465), .09)!;
  c.drawPath(
    shape,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0, .38, .77, .78, 1],
        colors: [
          Color.lerp(base, Colors.white, .12)!,
          base,
          base,
          Color.lerp(base, const Color(0xff423326), .12)!,
          Color.lerp(base, const Color(0xff423326), .2)!,
        ],
      ).createShader(bounds),
  );
  c.drawPath(
    shape,
    Paint()
      ..color = Color.lerp(base, const Color(0xff382e21), .34)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85
      ..strokeJoin = StrokeJoin.round,
  );
}

void fruit(Canvas c, double x, double y, double w, double h, Color color) {
  final r = Rect.fromCenter(center: Offset(x, y), width: w, height: h);
  if (w < 13 || h < 13 || w / h > 1.8 || h / w > 1.8) {
    printShape(c, Path()..addOval(r), color);
    return;
  }
  final a = w / 2, b = h / 2;
  printShape(
    c,
    Path()
      ..moveTo(x, y - b)
      ..cubicTo(x + a * .68, y - b, x + a, y - b * .47, x + a, y)
      ..cubicTo(x + a, y + b * .61, x + a * .49, y + b, x, y + b)
      ..cubicTo(x - a * .62, y + b, x - a, y + b * .52, x - a, y)
      ..cubicTo(x - a, y - b * .65, x - a * .51, y - b, x, y - b)
      ..close(),
    color,
  );
}

void carton(
  Canvas c,
  double x,
  double y,
  double w,
  double h,
  double r,
  Color color,
) {
  printShape(
    c,
    Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(r * .72),
      ),
    ),
    color,
  );
}

const _labels = {
  'молоко': ('МОЛОКО', 0xff265a91, 0xfffffef1, 0),
  'сливки': ('СЛИВКИ', 0xff784732, 0xffffe7b6, 0),
  'сок': ('СОК', 0xff386b31, 0xffffbe49, 0),
  'кефир': ('КЕФИР', 0xff307257, 0xfffcfaea, 1),
  'айран': ('АЙРАН', 0xff285478, 0xfff8fbf8, 1),
  'ряженка': ('РЯЖЕНКА', 0xff944820, 0xffead1ae, 1),
  'растительное масло': ('МАСЛО', 0xff6a6328, 0xffe6af31, 1),
  'лимонад': ('ЛИМОН', 0xff477025, 0xffedd353, 1),
  'кетчуп': ('КЕТЧУП', 0xff862520, 0xffbe4125, 1),
  'горчица': ('ГОРЧИЦА', 0xff764425, 0xffe8ad41, 1),
  'варенье': ('ДЖЕМ', 0xff79352c, 0xffa43a2e, 2),
  'мед': ('МЁД', 0xff87441d, 0xffe8a029, 2),
  'кофе': ('КОФЕ', 0xff493328, 0xff885533, 2),
  'горошек': ('ГОРОШЕК', 0xff245363, 0xff699053, 2),
  'оливки': ('ОЛИВКИ', 0xff51572a, 0xff92904b, 2),
  'икра': ('ИКРА', 0xff792920, 0xffeb6535, 2),
  'йогурт': ('ЙОГУРТ', 0xff883651, 0xfffff7ee, 3),
  'сметана': ('СМЕТАНА', 0xff22678a, 0xfffcfff6, 3),
  'творог': ('ТВОРОГ', 0xff4b5685, 0xffe8effd, 3),
};
bool pack(Canvas c, String name) {
  final item = _labels[name];
  if (item == null) return false;
  final (text, a, b, type) = item;
  final ink = Color(a), fill = Color(b);
  const paper = Color(0xfffffae9);
  void box(double x, double y, double w, double h, Color col) =>
      carton(c, x, y, w, h, 2, col);
  void poly(List<Offset> pts) =>
      printShape(c, Path()..addPolygon(pts, true), fill);
  switch (type) {
    case 0:
      poly(const [
        Offset(12, 57),
        Offset(12, 17),
        Offset(21, 6),
        Offset(43, 6),
        Offset(52, 17),
        Offset(52, 57),
      ]);
      box(20, 3, 24, 5, ink);
      box(12, 17, 40, 7, ink);
      box(12, 46, 40, 11, ink);
      box(44, 17, 8, 40, const Color(0x26123241));
    case 1:
      printShape(
        c,
        Path()
          ..moveTo(23, 7)
          ..lineTo(41, 7)
          ..lineTo(41, 15)
          ..quadraticBezierTo(49, 19, 49, 26)
          ..lineTo(49, 54)
          ..quadraticBezierTo(49, 58, 44, 58)
          ..lineTo(20, 58)
          ..quadraticBezierTo(15, 58, 15, 54)
          ..lineTo(15, 26)
          ..quadraticBezierTo(15, 19, 23, 15)
          ..close(),
        fill,
      );
      box(21, 3, 22, 6, ink);
      box(15, 24, 34, 4, ink);
      box(15, 28, 34, 19, paper);
      box(18, 19, 2, 34, const Color(0x55ffffff));
    case 2:
      carton(c, 10, 14, 44, 43, 9, fill);
      box(10, 11, 44, 7, ink);
      box(10, 24, 44, 23, paper);
      box(11, 44, 42, 3, ink);
    case 3:
      poly(const [
        Offset(8, 21),
        Offset(56, 21),
        Offset(50, 56),
        Offset(14, 56),
      ]);
      box(6, 16, 52, 7, ink);
      fruit(c, 32, 47, 10, 7, ink);
  }
  final label = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Roboto',
        fontFamilyFallback: const ['Segoe UI', 'Arial'],
        fontSize: type == 1 ? 7 : 8,
        fontWeight: FontWeight.w900,
        color: ink,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  label.paint(c, Offset(32 - label.width / 2, 35 - label.height / 2));
  label.dispose();
  return true;
}
