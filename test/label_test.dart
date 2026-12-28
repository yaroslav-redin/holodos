import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart' hide Row;
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart';
import 'package:fridge_graveyard/mark.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('Дата со временем после серии', () {
    for (final ai in ['7003', '73']) {
      final p = parseMark(
        '010301762042200321ABC123\x1d${ai}2702101030\x1d93abcd',
      )!;
      expect(limit(p), DateTime(2027, 2, 10, 10, 30));
      expect(remainingDays(p, DateTime(2027, 2, 10, 10, 30)), -1);
      expect(displayDate(p['expiry']), '10 февраля 2027, 10:30');
    }
    expect(parseMark('(01)03017620422003(7003)2702102560')!['expiry'], isNull);
  });
  test('Кандидаты с этикетки без дублей и невозможных дат', () {
    expect(labelDates('01.02.27  1/2/2027 31.02.27\n 09 - 03 - 2027'), [
      '2027-02-01',
      '2027-03-09',
    ]);
  });
  test('У каждой партии свои операции и одно фото на товар', () async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    addTearDown(s.db.close);
    await s.add({
      'name': 'Сыр',
      'qty': 10000,
      'unit': 'г',
      'place': places[1],
      'barcode': '12345678',
      'image': Uint8List.fromList([1, 2]),
    }, count: 2);
    await s.take(1, 1000, 'loss');
    await s.take(1, 1000, 'eat');
    await s.take(2, 1000, 'eat');
    await s.eraseLot(1);
    expect((await s.db.query('events')).single['lot'], 2);
    expect((await s.db.query('lots')).single['qty'], 9000);
    expect(await s.db.query('photos'), hasLength(1));
    await s.eraseLot(2);
    for (final table in ['events', 'lots', 'photos']) {
      expect(await s.db.query(table), isEmpty);
    }
  });
  testWidgets('Отмена и подтверждение удаления', (t) async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    addTearDown(s.db.close);
    await s.add({'name': 'Сыр', 'qty': 10000, 'unit': 'г', 'place': places[1]});
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Сыр'));
    await t.pumpAndSettle();
    for (final action in ['Отмена', 'Удалить']) {
      final button = find.text('Удалить безвозвратно');
      await t.scrollUntilVisible(
        button,
        230,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.text(action).last);
      await t.pumpAndSettle();
      expect(await s.db.query('lots'), hasLength(action == 'Отмена' ? 1 : 0));
    }
    expect(await s.db.query('events'), isEmpty);
  });
}
