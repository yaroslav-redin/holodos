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
  for (final dark in [false, true]) {
    testWidgets('Карточка, порции и вкладки, тёмная тема $dark', (t) async {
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
          for (final family in [
            'Roboto',
            'Segoe UI',
            'Arial',
            'MaterialIcons',
          ]) {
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
      await s.db.insert('appearance', {
        'id': 1,
        'accent': dark ? 1 : 0,
        'dark': dark ? 1 : 0,
      });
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
            'dist/$name-$dark-1.10.png',
          ).writeAsBytes(data!.buffer.asUint8List());
          img.dispose();
        });
      }

      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await snap('home');
      await tap(find.byTooltip('Молоко'));
      await snap('card');
      expect(find.text('800 мл из 900 мл'), findsOneWidget);
      await tap(find.text('Выпить'));
      await tap(find.text('25%'));
      await snap('portion');
      expect(find.text('Останется · 600 мл'), findsOneWidget);
      await tap(find.text('Списать'));
      expect((await s.db.query('lots', where: 'id=1')).single['qty'], 600000);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      for (final page in ['Запасы', 'Статистика', 'Кладбище']) {
        await tap(find.byTooltip(page));
        await snap(page);
        if (page == 'Запасы') {
          await tap(find.text('Все'));
          await tap(find.text('Овощной ящик').last);
          expect(find.text('Молоко'), findsNothing);
          expect(find.text('Клубника'), findsOneWidget);
        }
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}
