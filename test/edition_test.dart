import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/barcode.dart';
import 'package:fridge_graveyard/mark.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Дверца открывается после первого кадра и заставка исчезает', (
    t,
  ) async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    await t.pumpWidget(Cold(s));
    await t.pump(const Duration(milliseconds: 500));
    expect(
      find
          .byType(AbsorbPointer)
          .evaluate()
          .where(
            (e) => find
                .descendant(
                  of: find.byWidget(e.widget),
                  matching: find.byType(Transform),
                )
                .evaluate()
                .isNotEmpty,
          ),
      isNotEmpty,
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('opening')), findsNothing);
    expect(find.text('Холодос'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
  const prefix = '0103017620422003';
  test('GS1 партия, выпуск и годность', () {
    final p = parseMark(
      '${prefix}112612011727010110AB12\x1d21X54321\x1d93abcd',
    )!;
    expect(p['barcode'], '3017620422003');
    expect(p['batch'], 'AB12');
    expect(p['made'], '2026-12-01');
    expect(p['expiry'], '2027-01-01');
    expect(p['serial'], 'X54321');
  });
  test('В серийном номере и проверочном коде не ищем даты', () {
    final p = parseMark('${prefix}21X17260101\x1d9317261231')!;
    expect(p['expiry'], isNull);
    expect(p['serial'], 'X17260101');
    expect(parseMark('0103017620422004'), isNull);
    expect(gsDate('260230'), isNull);
    expect(parseMark('(01)03017620422003(15)280200')!['best'], '2028-02-29');
  });
  test(
    'Фото загружается один раз, сохраняется после перезапуска, серия не копируется',
    () async {
      final dir = await Directory.systemTemp.createTemp('holodos');
      final path = '${dir.path}/test.db';
      final bytes = await File(
        'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
      ).readAsBytes();
      int requests = 0;
      final client = MockClient((request) async {
        requests++;
        if (request.url.host == 'images.openfoodfacts.org') {
          return http.Response.bytes(bytes, 200);
        }
        return http.Response(
          jsonEncode({
            'product': {
              'product_name': 'Milk',
              'image_front_small_url':
                  'https://images.openfoodfacts.org/pic.jpg',
            },
          }),
          200,
        );
      });
      final s = await Store.open(databaseFactoryFfi, path);
      final p = await scanProduct(s, '3017620422003', client);
      await s.add({
        'name': 'Milk',
        'qty': 1,
        'barcode': p['barcode'],
        'image': p['image'],
        'serial': 'S1',
        'batch': 'A',
      });
      await s.db.close();
      final reopened = await Store.open(databaseFactoryFfi, path);
      final offline = await scanProduct(reopened, '3017620422003', client);
      expect(offline['image'], bytes);
      expect(offline['serial'], isNull);
      expect(offline['batch'], isNull);
      expect(requests, 2);
      await reopened.db.close();
      await databaseFactoryFfi.deleteDatabase(path);
      await dir.delete();
    },
  );
  testWidgets('Фото и статистика без указания цены', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    final bytes = File(
      'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
    ).readAsBytesSync();
    await s.add({
      'name': 'Сыр',
      'qty': 1,
      'unit': 'шт.',
      'place': places.first,
      'image': bytes,
      'barcode': '12345678',
    });
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.text('Фото'));
    await t.pumpAndSettle();
    expect(find.byType(Image), findsWidgets);
    expect((await s.db.query('display_mode')).single['photos'], 1);
    await t.tap(find.byTooltip('Сыр'));
    await t.pumpAndSettle();
    expect(find.textContaining('Фото · Open Food Facts'), findsOneWidget);
    await t.ensureVisible(find.text('Редактировать'));
    await t.pumpAndSettle();
    await t.tap(find.text('Редактировать'));
    await t.pumpAndSettle();
    expect(find.text('Редактирование'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('product-form')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    Navigator.pop(t.element(find.text('Редактирование')));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Статистика'));
    await t.pumpAndSettle();
    expect(find.text('Запасы сейчас'), findsOneWidget);
    expect(find.text('Упаковок · 1'), findsOneWidget);
    expect(find.text('Без даты'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
}
