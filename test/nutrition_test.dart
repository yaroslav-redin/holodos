import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart' hide Row;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/barcode.dart';
import 'package:fridge_graveyard/store.dart';
import 'package:fridge_graveyard/transfer.dart';
import 'package:fridge_graveyard/nutrition.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final factory = databaseFactoryFfiNoIsolate;
  final milk = <String, dynamic>{
    'name': 'Молоко',
    'unit': 'мл',
    'qty': 900000,
    'place': places[1],
    'protein': 3.2,
    'fat': 2.5,
    'carbs': 4.7,
    'kcal': 54,
    'barcode': '12345678',
  };
  Future<Store> open() async {
    final s = await Store.open(
      factory,
      inMemoryDatabasePath,
      clock: () => DateTime(2026, 12, 17),
    );
    addTearDown(s.db.close);
    return s;
  }

  test(
    'Обновление 7 → 8 не приписывает БЖУ старым продуктам и событиям',
    () async {
      final d = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(d.close);
      for (final table in ['lots', 'events']) {
        await d.execute(
          'CREATE TABLE $table(id INTEGER PRIMARY KEY,qty INTEGER)',
        );
        await d.insert(table, {'qty': 123});
      }
      await Store.upgrade(d, 7, 8);
      for (final table in ['lots', 'events']) {
        final row = (await d.query(table)).single;
        expect(row['qty'], 123);
        for (final k in macros.keys) {
          expect(row.containsKey(k), isTrue);
          expect(row[k], isNull);
        }
      }
    },
  );
  test('Килограммы, литры, граммы, миллилитры и штуки', () {
    for (final unit in ['кг', 'г', 'л', 'мл']) {
      expect(portionValue({...milk, 'unit': unit}, 'protein', 250000), 8);
    }
    expect(portionValue({...milk, 'unit': 'шт.'}, 'fat', 3), 7.5);
    expect(foodValue('2,75', 'fat'), 2.75);
    expect(foodValue('0', 'fat'), 0);
    for (final bad in ['-1', '101', 'NaN', '', null]) {
      expect(foodValue(bad, 'fat'), isNull);
    }
  });
  test('Ответ Open Food Facts и локальный поиск', () async {
    final s = await open();
    final result = await fetchProduct(
      '12345678',
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'product': {
              'nutriments': {
                'proteins_100g': 3.2,
                'fat_100g': '2.5',
                'carbohydrates_100g': 0,
              },
            },
          }),
          200,
        ),
      ),
    );
    await s.add({...milk, ...nutritionOf(result)});
    final saved = await s.byCode('12345678');
    expect(saved!['protein'], 3.2);
    expect(saved['fat'], 2.5);
    expect(saved['carbs'], 0);
  });
  test(
    'Состав сохраняется на момент расхода и переносится с историей',
    () async {
      final s = await open();
      await s.add(milk);
      await s.take(1, 250000, 'eat');
      await s.db.update('lots', {'protein': 5.0});
      final id = await s.take(1, 50000, 'eat');
      await s.undo(id);
      await s.take(1, 100000, 'loss', 'Порча');
      final copy = await FridgeCopy.capture(s);
      final imported = await FridgeCopy.decode(copy.encode());
      final p = imported.items.single;
      expect(p.lot['protein'], 5);
      expect(p.events, hasLength(2));
      expect(p.events.first['protein'], 8);
      expect(p.events.first['fat'], 6.25);
      expect(p.events.first['carbs'], closeTo(11.75, 0.00001));
      expect(p.events.last['protein'], 5);
      expect(p.lot['qty'], 550000);
      final old = gzip.encode(
        utf8.encode(
          jsonEncode([
            copy.created.toIso8601String(),
            [
              [
                (p.pack().first as List).sublist(0, 23),
                [for (final e in p.pack().last as List) e.sublist(0, 6)],
              ],
            ],
            {},
          ]),
        ),
      );
      final legacy = await FridgeCopy.decode(
        'HOLODOS1:${base64Url.encode([...sha256.convert(old).bytes, ...old])}',
      );
      expect(legacy.items.single.lot['protein'], isNull);
      expect(legacy.items.single.events.first['fat'], isNull);
    },
  );
  testWidgets('День, месяц, остатки и неполные данные', (t) async {
    final today = DateTime(2026, 12, 17);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MacroPanel(
              stock: [milk],
              eaten: [
                {'stamp': day(today), 'protein': 8.0, 'fat': 0.0},
                {
                  'stamp': '2026-12-10',
                  'protein': 4.5,
                  'fat': 1.0,
                  'carbs': 2.0,
                },
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('1 г'), findsOneWidget);
    expect(find.text('Нет данных'), findsOneWidget);
    expect(find.text('12,5 г'), findsOneWidget);
    await t.tap(find.text('В запасе'));
    await t.pumpAndSettle();
    expect(find.text('28,8 г'), findsOneWidget);
  });
  testWidgets('Карточка, ручная правка, порция и статистика без потерь', (
    t,
  ) async {
    final s = await open();
    await s.add(milk);
    await s.take(1, 250000, 'eat');
    await s.take(1, 100000, 'loss', 'Порча');
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Молоко'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Изменить КБЖУ'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Изменить КБЖУ'));
    await t.pumpAndSettle();
    final field = find.byKey(const ValueKey('food-protein'));
    await t.enterText(field, '120');
    await t.tap(find.text('Готово'));
    await t.pumpAndSettle();
    expect(find.text('Введите от 0 до 100 г'), findsOneWidget);
    await t.enterText(field, '3,9');
    await t.tap(find.text('Готово'));
    await t.pumpAndSettle();
    expect((await s.db.query('lots')).single['protein'], 3.9);
    await t.tap(find.byTooltip('Статистика'));
    await t.pumpAndSettle();
    await t.tap(find.text('КБЖУ'));
    await t.pumpAndSettle();
    expect(find.text('8 г'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
