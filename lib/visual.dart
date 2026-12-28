import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'art.dart';
import 'store.dart' hide Row;

const accents = {
  'Зелёный': Color(0xff139575),
  'Синий': Color(0xff2878ed),
  'Красный': Color(0xffe44553),
  'Жёлтый': Color(0xffffc021),
  'Фиолетовый': Color(0xff8854e9),
};
const darkAccents = [
  Color(0xff51e0b0),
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
    onPrimary: dark ? const Color(0xff121920) : Colors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      constraints: const BoxConstraints(maxWidth: 620),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: scheme.surface,
      headerBackgroundColor: scheme.primaryContainer,
      headerForegroundColor: scheme.onPrimaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHigh.withAlpha(100),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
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
      padding: const EdgeInsets.only(bottom: 14),
      child: Frost(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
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
        borderRadius: BorderRadius.circular(16),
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
  const Frost({
    super.key,
    required this.child,
    this.radius = 22,
    this.blur = false,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withAlpha(dark ? 38 : 200)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [
                  scheme.surfaceContainerHighest.withAlpha(190),
                  scheme.surfaceContainer.withAlpha(172),
                ]
              : [Colors.white.withAlpha(224), Colors.white.withAlpha(137)],
        ),
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: panel,
            )
          : panel,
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
        ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(16))),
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
                                    borderRadius: BorderRadius.circular(16),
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
