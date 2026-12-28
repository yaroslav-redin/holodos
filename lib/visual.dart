import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'art.dart';
import 'store.dart' hide Row;

const accents = {
  'Зелёный': Color(0xff387552),
  'Синий': Color(0xff2878ed),
  'Красный': Color(0xffe44553),
  'Жёлтый': Color(0xffffc021),
  'Фиолетовый': Color(0xff8854e9),
};
const darkAccents = [
  Color(0xff80c09c),
  Color(0xff85beff),
  Color(0xffff949b),
  Color(0xffffd850),
  Color(0xffc7a6ff),
];
const lightAccents = [
  green,
  Color(0xff185ccc),
  Color(0xffc22a42),
  Color(0xff876000),
  Color(0xff7034c8),
];
ThemeData appTheme(int index, bool dark) {
  final hue = accents.values.elementAt(index);
  final base = ColorScheme.fromSeed(
    seedColor: hue,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  final primary = (dark ? darkAccents : lightAccents)[index];
  final scheme = base.copyWith(
    primary: primary,
    surface: dark ? const Color(0xff191c1b) : const Color(0xfffaf9f5),
    onSurface: dark ? const Color(0xffeeefea) : const Color(0xff222e28),
    surfaceContainerLow: dark ? const Color(0xff242826) : Colors.white,
    surfaceContainer: dark ? const Color(0xff2b302d) : const Color(0xffebece6),
    surfaceContainerHigh: dark
        ? const Color(0xff353b37)
        : const Color(0xfff4f4ef),
    outlineVariant: dark ? const Color(0xff414943) : const Color(0xffdde1d9),
    primaryContainer: Color.alphaBlend(
      primary.withAlpha(dark ? 46 : 27),
      dark ? const Color(0xff242826) : Colors.white,
    ),
    onPrimaryContainer: primary,
    onPrimary: dark ? const Color(0xff121920) : Colors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    dividerColor: scheme.outlineVariant,
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        ),
        side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainer,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide(color: scheme.outlineVariant),
      selectedColor: scheme.primaryContainer,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontWeight: FontWeight.w700,
        letterSpacing: -.55,
      ),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    scaffoldBackgroundColor: scheme.surface,
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      titleTextStyle: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: 620),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: scheme.surface,
      headerBackgroundColor: scheme.primaryContainer,
      headerForegroundColor: scheme.onPrimaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: index == 3 ? hue : primary,
        foregroundColor: index == 3 ? ink : scheme.onPrimary,
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      fillColor: scheme.surfaceContainerHigh.withAlpha(100),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}

class GroupPanel extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Widget> children;
  const GroupPanel(this.label, this.icon, this.children, {super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
          Frost(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DayPill extends StatelessWidget {
  final int days;
  const DayPill(this.days, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = freshnessColor(days)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(29),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(backgroundColor: color, radius: 5),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              dayLabel(days),
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class Frost extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool blur;
  final Color? tint;
  const Frost({
    super.key,
    required this.child,
    this.radius = 14,
    this.tint,
    this.blur = false,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tint ?? scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(blur ? 0 : radius),
        border: blur
            ? Border(top: BorderSide(color: scheme.outlineVariant))
            : Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }
}

Color? freshnessColor(int? days) => switch (days) {
  null => null,
  < 0 => Colors.black,
  <= 1 => const Color(0xffe12338),
  <= 3 => const Color(0xfff6770b),
  <= 7 => const Color(0xffffd21e),
  _ => const Color(0xff14b66c),
};
Widget productArt(Map<String, dynamic> lot, double size, bool photos) {
  Widget icon() => sprite(lot['icon'] ?? lot['name'], size);
  if (!photos || lot['image'] == null) return icon();
  return ClipRRect(
    borderRadius: BorderRadius.circular(size * .22),
    child: ColoredBox(
      color: Colors.white,
      child: Image.memory(
        lot['image'],
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => icon(),
      ),
    ),
  );
}

Widget marked(
  Map<String, dynamic> lot,
  DateTime now,
  double size, {
  bool photos = false,
}) {
  final n = remainingDays(lot, now);
  final color = freshnessColor(n);
  return SizedBox.square(
    dimension: size,
    child: Stack(
      children: [
        productArt(lot, size, photos),
        if (color != null)
          Positioned(
            top: 0,
            right: 0,
            child: Semantics(
              label: dayLabel(n!),
              child: Container(
                width: size > 60 ? 24 : 16,
                height: size > 60 ? 24 : 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 3),
                  ],
                ),
                child: n >= 0 && n <= 3
                    ? const Icon(
                        Icons.priority_high_rounded,
                        color: Colors.white,
                        size: 12,
                      )
                    : null,
              ),
            ),
          ),
      ],
    ),
  );
}

class ScannerMask extends CustomPainter {
  const ScannerMask();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .84, h = (w * .49).clamp(0.0, size.height * .72);
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: w,
      height: h,
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(11))),
      Paint()..color = const Color(0x84030f14),
    );
    for (final x in [-1.0, 1.0]) {
      for (final y in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(
          size.width / 2 + x * w / 2,
          size.height / 2 + y * h / 2,
        );
        canvas.scale(-x, -y);
        canvas.drawPath(
          Path()
            ..moveTo(0, 32)
            ..lineTo(0, 16)
            ..quadraticBezierTo(0, 0, 16, 0)
            ..lineTo(32, 0),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..color = Colors.white,
        );
        canvas.restore();
      }
    }
    canvas.drawLine(
      rect.centerLeft + const Offset(10, 0),
      rect.centerRight - const Offset(10, 0),
      Paint()
        ..strokeWidth = 2
        ..color = const Color(0xc263ffd3),
    );
  }

  @override
  bool shouldRepaint(ScannerMask old) => false;
}

class Logo extends CustomPainter {
  const Logo();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 100);
    final paint = Paint();
    void box(double x, double y, double w, double h, double r, Color color) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          paint..color = color,
        );
    final bg = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 100, 100),
      const Radius.circular(23),
    );
    c.drawRRect(
      bg,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff21ceb0), Color(0xff097e78), Color(0xff104758)],
        ).createShader(bg.outerRect),
    );
    const navy = Color(0xff10354a), snow = Colors.white;
    box(24, 12, 52, 76, 13, navy);
    box(27, 15, 46, 70, 11, snow);
    box(24, 39, 50, 4, 0, navy);
    box(32, 26, 4, 9, 2, navy);
    box(32, 48, 4, 13, 2, navy);
    for (final x in [44.0, 59.0]) {
      box(x, 26, 4, 6, 2, navy);
    }
    box(50, 31, 7, 4, 2, Colors.orange);
    box(65, 39, 8, 19, 4, const Color(0xffff6758));
    box(21, 37, 58, 8, 4, const Color(0xffff6758));
    box(34, 84, 8, 6, 2, navy);
    box(58, 84, 8, 6, 2, navy);
  }

  @override
  bool shouldRepaint(Logo old) => false;
}

class Entrance extends StatelessWidget {
  final Widget child;
  const Entrance({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1250),
      child: child,
      builder: (c, t, body) {
        final open = Curves.easeInOut.transform(((t - .12) / .56).clamp(0, 1));
        return Stack(
          fit: StackFit.expand,
          children: [
            body!,
            if (t < 1)
              AbsorbPointer(
                key: const ValueKey("opening"),
                child: Opacity(
                  opacity: ((1 - t) * 4).clamp(0, 1),
                  child: ColoredBox(
                    color: Theme.of(c).colorScheme.surface,
                    child: Center(
                      child: SizedBox(
                        width: 220,
                        height: 200,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 50,
                              top: 22,
                              child: Container(
                                width: 98,
                                height: 145,
                                decoration: BoxDecoration(
                                  color: const Color(0xffc7edf6),
                                  borderRadius: BorderRadius.circular(17),
                                  border: Border.all(width: 6, color: green),
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    sprite('Молоко', 34),
                                    sprite('Сыр', 34),
                                    sprite('Яблоко', 34),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 50,
                              top: 22,
                              child: Transform(
                                alignment: Alignment.centerLeft,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, .002)
                                  ..rotateY(-1.83 * open),
                                child: Container(
                                  width: 98,
                                  height: 145,
                                  decoration: BoxDecoration(
                                    color: green,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: const Center(
                                    child: CustomPaint(
                                      size: Size.square(80),
                                      painter: Logo(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 125 - 38 * open,
                              top: 86 - 14 * (1 - (2 * open - 1).abs()),
                              child: Transform.rotate(
                                angle: -.18 * open,
                                child: sprite('@', 94),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ShelfTrim extends Decoration {
  final int index;
  final bool dark;
  const ShelfTrim(this.index, this.dark);
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _Trim(index, dark);
}

class _Trim extends BoxPainter {
  final int index;
  final bool dark;
  _Trim(this.index, this.dark);
  @override
  void paint(Canvas c, Offset origin, ImageConfiguration cfg) {
    final w = cfg.size!.width, h = cfg.size!.height;
    c.save();
    c.translate(origin.dx, origin.dy);
    void strip(double x, double y, double width, double height, int color) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, width, height),
          const Radius.circular(2),
        ),
        Paint()..color = Color(color),
      );
    }

    if (index == 5) {
      for (double x = 6; x < w - 5; x += 6) {
        strip(x, 4 + x % 9, 1, h - 18, 0x126e3210);
      }
      strip(3, h - 6, w - 6, 2, 0xffdb9f6b);
    } else {
      strip(0, 4, 5, h - 10, 0x1e41625b);
      strip(w - 5, 4, 5, h - 10, 0x1e41625b);
      strip(3, h - 6, w - 6, 2, 0xbaffffff);
      if (index == 1) strip(w * .17, 1, w * .66, 3, 0xeaffffe2);
      if (index == 3 || index == 4) {
        strip(3, h - 16, w - 6, 12, dark ? 0x447cb8bf : 0x66b2d8d5);
        strip(3, h - 17, w - 6, 1.5, 0xdfffffff);
        if (index == 3) strip(w * .38, h - 15, w * .24, 4, 0xff7c9995);
      }
    }
    c.restore();
  }
}

class ReportRing extends CustomPainter {
  final List<int> values;
  final List<Color> colors;
  ReportRing(this.values, this.colors);
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final rect = (Offset.zero & s).deflate(7);
    final total = values.fold<int>(0, (n, v) => n + v);
    if (total == 0) {
      c.drawOval(rect, paint..color = colors.last.withAlpha(70));
      return;
    }
    double angle = -math.pi / 2;
    for (final (i, n) in values.indexed) {
      if (n == 0) continue;
      final sweep = math.pi * 2 * n / total;
      c.drawArc(
        rect,
        angle,
        sweep - (n == total ? 0 : math.min(sweep * .1, .045)),
        false,
        paint..color = colors[i],
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(ReportRing old) => true;
}
