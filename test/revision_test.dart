import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:fridge_graveyard/barcode.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('Дни и календарные месяцы', () {
    expect(calculateExpiry('2026-12-27', 7, 'дней'), '2027-01-03');
    expect(calculateExpiry('2024-01-31', 1, 'месяцев'), '2024-02-29');
    expect(calculateExpiry('2024-02-29', 1, 'лет'), '2025-02-28');
    expect(() => calculateExpiry('2026-01-01', 0, 'дней'), throwsArgumentError);
  });
  test('Предпросмотр не вращается', () {
    final c = PortraitScanner(formats: const []);
    c.value = c.value.copyWith(
      deviceOrientation: DeviceOrientation.landscapeRight,
    );
    expect(c.value.deviceOrientation, DeviceOrientation.portraitUp);
  });
  test('Редактирование после расхода и возврат', () async {
    final s = await Store.open(databaseFactoryFfi, inMemoryDatabasePath);
    await s.add({'name': 'Сок', 'unit': 'л', 'price': 12000, 'qty': 1000000});
    final id = await s.take(1, 400000, 'eat');
    final patch = {'name': 'Морс', 'unit': 'л', 'price': 15000, 'qty': 1200000};
    await expectLater(s.edit(1, {...patch, 'qty': 350000}), throwsStateError);
    await s.edit(1, patch);
    final r = (await s.db.query('lots')).single;
    expect(r['qty'], 800000);
    expect(r['cost'], 10200);
    await s.undo(id);
    expect((await s.db.query('lots')).single['cost'], 15000);
    await s.db.close();
  });
  test('Автозаполнение из сети, затем приоритет локальной карточки', () async {
    final s = await Store.open(databaseFactoryFfi, inMemoryDatabasePath);
    const code = '0123456789012';
    int calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'product': {'product_name_ru': 'Сок', 'quantity': '0,5 л'},
          }),
        ),
        200,
      );
    });
    final p = await scanProduct(s, code, client);
    expect(p['initial'], 500000);
    expect(p['unit'], 'л');
    await s.add({'barcode': code, 'name': 'Морс', 'qty': 500000});
    expect((await scanProduct(s, code, client))['name'], 'Морс');
    expect(calls, 1);
    expect(
      (await scanProduct(
        s,
        '12345678',
        MockClient((_) async => http.Response('', 404)),
      ))['barcode'],
      '12345678',
    );
    await s.db.close();
  });
  testWidgets('Карточка, правка и исчезновение сообщения', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
      clock: () => DateTime(2026, 12, 17),
    );
    for (final (i, name) in [
      'Рыба',
      'Молоко',
      'Сыр',
      'Яблоко',
      'Яйца',
      'Хлеб',
      'Морковь',
      'Огурец',
      'Сок',
      'Соус',
      'Бананы',
    ].indexed) {
      await s.add({
        'name': name,
        'unit': 'г',
        'qty': 500000,
        'expiry': day(
          DateTime(2026, 12, 17 + [12, 1, 3, 6, 8, 2, 7, -1, 0, 20, 4][i]),
        ),
        'place': places[[0, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5][i]],
      });
    }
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
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/home-preview.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await t.tap(find.byTooltip('Статистика'));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/stats15.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await t.tap(find.byTooltip('Домой'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Настройки'));
      await t.pumpAndSettle();
      await t.tap(find.text('Тёмная тема'));
      await t.pumpAndSettle();
      await t.tap(find.text('Фиолетовый'));
      await t.pumpAndSettle();
      Navigator.pop(t.element(find.text('Настройки').last));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/dark-preview.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    await t.tap(find.byTooltip('Молоко'));
    await t.pumpAndSettle();
    await t.tap(find.text('Редактировать'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Кефир');
    await t.pumpAndSettle();
    await t.tap(find.text('Сохранить изменения'));
    await t.pumpAndSettle();
    expect(find.text('Кефир'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Изменения сохранены'), findsNothing);
    await t.ensureVisible(find.text('Съесть'));
    await t.tap(find.text('Съесть'));
    await t.pumpAndSettle();
    await t.tap(find.text('Списать'));
    await t.pumpAndSettle();
    expect(find.text('Отменить'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    expect(find.text('Отменить'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
}
