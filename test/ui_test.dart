import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('Месяц и время', () {
    expect(
      readable(DateTime(2024, 2, 29, 9, 3), time: true),
      '29 февраля 2024, 09:03',
    );
  });
  testWidgets('Списания с неполной стоимостью', (t) async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
      clock: () => DateTime(2026, 12, 17),
    );
    addTearDown(s.db.close);
    for (final id in [1, 2]) {
      await s.add({
        'name': 'Сыр',
        'qty': 1000000,
        'unit': 'л',
        'place': places[1],
        if (id == 1) 'price': 12000,
      });
      await s.take(id, 1000000, 'loss', 'Испортилось');
    }
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Кладбище'));
    await t.pumpAndSettle();
    expect(find.text('Списаний за месяц: 2'), findsOneWidget);
    expect(find.text('Цена известна для 1 из 2 списаний'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Испортилось'),
      ),
      findsWidgets,
    );
    expect(find.textContaining('17 декабря 2026'), findsWidgets);
  });
  testWidgets('Ручной код и заполнение из локальной базы', (t) async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    await s.add({
      'name': 'Кефир',
      'barcode': '0123456789012',
      'qty': 500000,
      'unit': 'мл',
      'place': places[1],
    });
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Добавить'));
    await t.pumpAndSettle();
    await t.tap(find.text('Штрихкод'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '0123456789012');
    await t.tap(find.text('Найти на устройстве'));
    await t.pumpAndSettle();
    expect(find.text('Из ваших покупок'), findsOneWidget);
    await t.tap(find.text('Вставить в форму'));
    await t.pumpAndSettle();
    expect(find.text('500'), findsOneWidget);
    final details = find.text('Дополнительные сведения');
    await t.ensureVisible(details);
    await t.pumpAndSettle();
    await t.tap(details);
    await t.pumpAndSettle();
    expect(find.text('Штрихкод · 0123456789012'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(1366, 768),
  ]) {
    testWidgets('Полки, форма и карточка $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final s = await Store.open(
        databaseFactoryFfiNoIsolate,
        inMemoryDatabasePath,
        clock: () => DateTime(2026, 12, 17),
      );
      await s.add({
        'name': 'Молоко',
        'qty': 1000000,
        'price': 12000,
        'unit': 'л',
        'place': places[1],
        'expiry': '2026-12-18',
      });
      await t.pumpWidget(Cold(s));
      await t.pumpAndSettle();
      expect(find.text('Морозилка'), findsOneWidget);
      await t.tap(find.byTooltip('Молоко'));
      await t.pumpAndSettle();
      expect(find.text('1 л из 1 л'), findsOneWidget);
      await t.tap(find.byTooltip('Добавить'));
      await t.pumpAndSettle();
      expect(find.text('Новая покупка'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Сыр');
      await t.enterText(find.byKey(const ValueKey('quantity')), '250');
      await t.ensureVisible(find.text('Добавить товар'));
      await t.pumpAndSettle();
      await t.tap(find.text('Добавить товар'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Сыр'), findsOneWidget);
      await t.tap(find.byTooltip('Кладбище'));
      await t.pumpAndSettle();
      expect(find.text('Списаний пока нет'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await s.db.close();
    });
  }
}
