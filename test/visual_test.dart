import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:fridge_graveyard/visual.dart';
import 'package:fridge_graveyard/icon_catalog.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Иконка в формах покупки и редактирования', (t) async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> pick(String name) async {
      await tap(find.text('Иконка'));
      await t.enterText(find.byType(TextField).last, name);
      await t.pumpAndSettle();
      await tap(find.text(name).last);
      await tap(
        find.text(name == 'Борщ' ? 'Сохранить изменения' : 'Добавить товар'),
      );
    }

    await tap(find.byTooltip('Добавить'));
    await t.enterText(find.byType(TextField).first, 'Обед');
    await t.enterText(find.byKey(const ValueKey('quantity')), '200');
    await t.pumpAndSettle();
    await pick('Шаурма');
    expect((await s.db.query('lots')).single['icon'], 'Шаурма');
    await tap(find.byTooltip('Обед'));
    await tap(find.text('Редактировать'));
    await pick('Борщ');
    expect((await s.db.query('lots')).single['icon'], 'Борщ');
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
  test('164 иконки и автоматический подбор', () {
    expect(foods.length, 164);
    expect(foodIcon('кокосовое масло'), 'Растительное масло');
    expect(foodIcon('нут 300 г'), 'Нут');
    expect(foodIcon('персики'), 'Персик');
  });
  test('Границы цветных отметок и календарь', () {
    final now = DateTime(2026, 12, 30, 19);
    for (final n in [-1, 0, 1, 2, 3, 4, 7, 8]) {
      final days = remainingDays({
        'expiry': day(now.add(Duration(days: n))),
      }, now);
      expect(days, n);
      expect(
        freshnessColor(days),
        [
          Colors.black,
          const Color(0xffe12338),
          const Color(0xfff6770b),
          const Color(0xffffd21e),
          const Color(0xff14b66c),
        ][n < 0
            ? 0
            : n <= 1
            ? 1
            : n <= 3
            ? 2
            : n <= 7
            ? 3
            : 4],
      );
    }
    expect(remainingDays({'opened': '2026-12-30T18:00', 'hours': 1}, now), -1);
    expect(remainingDays({}, now), isNull);
    expect(dayLabel(11), '11 дней');
    expect(dayLabel(21), '21 день');
  });
  testWidgets('Темы и сохранение оформления после перезапуска', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
      clock: () => DateTime(2026, 12, 30),
    );
    await s.add({
      'name': 'Манго',
      'qty': 1,
      'unit': 'шт.',
      'expiry': '2027-01-03',
      'place': places[5],
    });
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Настройки'));
    await t.pumpAndSettle();
    await t.tap(find.text('Тёмная тема'));
    await t.pumpAndSettle();
    for (final v in accents.keys) {
      await t.ensureVisible(find.text(v));
      await t.pumpAndSettle();
      await t.tap(find.text(v));
      await t.pumpAndSettle();
    }
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    final theme = Theme.of(t.element(find.text('Холодос')));
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, darkAccents.last);
    await t.tap(find.byTooltip('Запасы'));
    await t.pumpAndSettle();
    expect(find.text('4 дня'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
}
