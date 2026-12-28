import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Store s;
  setUp(() async {
    s = await Store.open(databaseFactoryFfi, inMemoryDatabasePath);
  });
  tearDown(() async => s.db.close());
  test('молоко', () async {
    await s.add({'qty': 1000000, 'price': 12000, 'kcal': 52});
    await s.take(1, 400000, 'eat');
    expect((await s.db.query('events')).single['energy'], 208);
    final id = await s.take(1, 600000, 'loss');
    await s.undo(id);
    await s.undo(id);
    final r = (await s.db.query('lots')).single;
    expect(r['cost'], 7200);
    expect(amount(r['qty'] as int, 'л'), '600 мл');
    await expectLater(s.take(1, 600001, 'eat'), throwsStateError);
  });
  test('копейки', () async {
    await s.add({'qty': 3, 'price': 10000});
    for (int i = 0; i < 3; i++) {
      await s.take(1, 1, 'eat');
    }
    expect(
      (await s.db.rawQuery('select sum(cost) from events')).single.values.first,
      10000,
    );
  });
  test('сроки', () {
    final r = {
      'expiry': '2026-12-25',
      'hours': 48,
      'opened': '2026-12-17T18:00',
    };
    expect(limit(r), DateTime(2026, 12, 19, 18));
    expect(limit({...r, 'opened': null}), DateTime(2026, 12, 26));
    expect(
      status({...r, 'expiry': '2026-12-17'}, DateTime(2026, 12, 18)),
      'Истёк',
    );
  });
  test('единицы', () {
    expect(parse('1,2', 1000000), 1200000);
    expect(parse('1,2', 1), isNull);
  });
}
