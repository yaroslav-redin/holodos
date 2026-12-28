import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Windows — одна вкладка и крупная полка', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
      clock: () => DateTime(2026, 12, 17),
    );
    await s.add({
      'name': 'Молоко',
      'brand': 'Простоквашино',
      'unit': 'мл',
      'qty': 900000,
      'price': 12000,
      'expiry': '2026-12-25',
      'place': places[1],
    });
    await s.take(1, 100000, 'eat');
    addTearDown(s.db.close);
    if (const bool.fromEnvironment('PREVIEW')) {
      await t.runAsync(() async {
        for (final family in ['Roboto', 'Segoe UI', 'Arial', 'MaterialIcons']) {
          final path = family == 'MaterialIcons'
              ? 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf'
              : 'C:/Windows/Fonts/segoeui.ttf';
          if (await File(path).exists()) {
            final loader = FontLoader(family)
              ..addFont(
                File(path).readAsBytes().then((v) => ByteData.sublistView(v)),
              );
            await loader.load();
          }
        }
      });
    }
    final key = GlobalKey();
    await s.db.insert('appearance', {'id': 1, 'accent': 0, 'dark': 0});
    await s.add({
      'name': 'Клубника',
      'qty': 250000,
      'unit': 'г',
      'place': places[3],
      'expiry': '2026-12-19',
    });
    await s.add({
      'name': 'Сыр',
      'qty': 200000,
      'unit': 'г',
      'place': places[2],
      'expiry': '2026-12-22',
    });
    await s.take(3, 50000, 'loss', 'Порча');
    await t.pumpWidget(RepaintBoundary(key: key, child: Cold(s)));
    await t.pumpAndSettle();
    Future<void> snap(String name) async {
      if (!const bool.fromEnvironment('PREVIEW')) return;
      await t.runAsync(() async {
        final img =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'dist/$name-2.0.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        img.dispose();
      });
    }

    for (final size in [
      const Size(1536, 810),
      const Size(1366, 768),
      const Size(540, 720),
    ]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      expect(find.text('Запасы'), findsOneWidget);
      expect(find.text('Холодос'), findsOneWidget);
      final shelf = t.getRect(find.text('Верхняя полка'));
      expect(shelf.left, greaterThan(size.width / 2 - 500));
      final product = find
          .ancestor(
            of: find.byTooltip('Молоко'),
            matching: find.byType(IconButton),
          )
          .first;
      expect(
        t.getSize(product).width,
        greaterThanOrEqualTo(size.width > 900 ? 64 : 40),
      );
      expect(
        t.getCenter(find.byTooltip('Добавить')).dx,
        closeTo(size.width / 2, 2),
      );
      if (size.width == 1536) await snap('Windows');
      await t.tap(find.byTooltip('Статистика'));
      await t.pumpAndSettle();
      expect(find.text('Холодос'), findsNothing);
      expect(find.text('Статистика'), findsNWidgets(2));
      await t.tap(find.byTooltip('Домой'));
      await t.pumpAndSettle();
    }
    await t.pumpWidget(const SizedBox());
  }, skip: !Platform.isWindows);
}
