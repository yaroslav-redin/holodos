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
  testWidgets('Остаток, цена и хранение на отдельном экране', (t) async {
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
    await t.pumpWidget(RepaintBoundary(key: key, child: Cold(s)));
    await t.pumpAndSettle();
    if (const bool.fromEnvironment('PREVIEW')) {
      await t.tap(find.byTooltip('Добавить'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Клубника');
      await t.enterText(find.byKey(const ValueKey('quantity')), '250');
      await t.pumpAndSettle();
      if (const bool.fromEnvironment('PREVIEW')) {
        await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'dist/add-2.0.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.tap(find.byTooltip('Отмена'));
      await t.pumpAndSettle();
    }
    await t.tap(find.byTooltip('Молоко'));
    await t.pumpAndSettle();
    await t.tap(find.text('Редактировать'));
    await t.pumpAndSettle();
    expect(find.text('800'), findsOneWidget);
    expect(find.text('До конца срока · 8 дней'), findsOneWidget);
    if (const bool.fromEnvironment('PREVIEW')) {
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'dist/edit-2.0.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    Future<void> tap(String label) async {
      final f = find.text(label);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await t.tap(find.byTooltip('Увеличить'));
    await t.pumpAndSettle();
    await tap('Дата + срок');
    expect(find.text('Единица срока'), findsWidgets);
    await tap('Годен до');
    await tap('Шкаф');
    await tap('Цена');
    await t.enterText(find.byType(TextField).last, '129,90');
    await tap('Готово');
    await tap('Сохранить изменения');
    final lot = (await s.db.query('lots')).single;
    expect(lot['qty'], 801000);
    expect(lot['initial'], 901000);
    expect(lot['price'], 12990);
    expect(lot['place'], 'Шкаф');
    expect(await s.db.query('events'), hasLength(1));
  });
}
