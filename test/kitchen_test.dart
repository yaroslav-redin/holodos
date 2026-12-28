import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/visual.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('Пять акцентов в обеих темах', () {
    for (final dark in [false, true]) {
      final themes = [for (int i = 0; i < 5; i++) appTheme(i, dark)];
      expect(themes.map((t) => t.colorScheme.primary).toSet().length, 5);
      expect(themes.map((t) => t.colorScheme.surface).toSet().length, 1);
      for (final theme in themes) {
        expect(theme.brightness, dark ? Brightness.dark : Brightness.light);
      }
    }
  });
  testWidgets('Срок доступен в карточке без цены', (t) async {
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
      clock: () => DateTime(2026, 12, 17),
    );
    addTearDown(s.db.close);
    await s.add({
      'name': 'Сок',
      'place': places[1],
      'qty': 500000,
      'unit': 'мл',
      'expiry': '2026-12-19',
    });
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Сок'));
    await t.pumpAndSettle();
    expect(find.text('Остаток'), findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Срок годности'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('19 декабря'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });
}
