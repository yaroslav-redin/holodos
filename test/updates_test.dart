import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:fridge_graveyard/barcode.dart';
import 'package:fridge_graveyard/store.dart';
import 'package:fridge_graveyard/reminders.dart';

void main() {
  const code = '0123456789012';
  test('Один кадр и сохранение нуля', () {
    final gate = ScanGate();
    expect(gate.accept([null, 'abc']), isNull);
    expect(gate.accept([code, code]), code);
    expect(gate.accept([code]), isNull);
  });
  test('Запрос OFF', () async {
    final p = await fetchProduct(
      code,
      MockClient((request) async {
        expect(request.url.scheme, 'https');
        expect(request.url.path, '/api/v2/product/$code.json');
        expect(request.headers['user-agent'], contains('Holodos'));
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'product': {
                'product_name_ru': 'Молоко',
                'nutriments': {'energy-kcal_100g': 52},
              },
            }),
          ),
          200,
        );
      }),
    );
    expect(p['name'], 'Молоко');
    expect(p['kcal'], 52);
    expect(p['fat'], isNull);
  });
  for (final status in [404, 429]) {
    test('HTTP $status', () async {
      await expectLater(
        fetchProduct(code, MockClient((_) async => http.Response('', status))),
        throwsFormatException,
      );
    });
  }
  test('Таймаут', () async {
    await expectLater(
      fetchProduct(
        code,
        MockClient((_) async => throw TimeoutException('offline')),
      ),
      throwsA(isA<TimeoutException>()),
    );
  });
  test('Обновление v1', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await db.execute('CREATE TABLE lots(id INTEGER PRIMARY KEY,name TEXT)');
    await db.insert('lots', {'name': 'Сыр'});
    await Store.upgrade(db, 1, 2);
    final row = (await db.query('lots')).single;
    expect(row['name'], 'Сыр');
    expect(row['barcode'], isNull);
    await db.close();
  });
  test('Повторная покупка, списание и возврат напоминаний', () async {
    final now = DateTime(2026, 12, 17, 18);
    final s = await Store.open(
      databaseFactoryFfi,
      inMemoryDatabasePath,
      clock: () => now,
    );
    await s.add({
      'name': 'Кефир',
      'barcode': code,
      'qty': 500000,
      'expiry': '2026-12-25',
      'hours': 48,
      'place': places[1],
    }, count: 2);
    await s.db.update('lots', {
      'opened': now.toUtc().toIso8601String(),
    }, where: 'id=1');
    expect(await s.lead(), isNull);
    await s.setLead(1);
    expect(await s.lead(), 1);
    Future<List<Reminder>> plan() async =>
        schedule(await s.db.query('lots'), now, 1);
    final alerts = await plan();
    expect(alerts.map((e) => e.at), [
      DateTime(2026, 12, 18, 9),
      DateTime(2026, 12, 19, 18),
      DateTime(2026, 12, 24, 9),
      DateTime(2026, 12, 26),
    ]);
    final id = await s.take(1, 500000, 'loss');
    expect((await plan()).length, 2);
    await s.undo(id);
    expect(await plan(), alerts);
    await s.add({'name': 'Исправление', 'barcode': code, 'qty': 1});
    await s.take(3, 1, 'eat');
    expect((await s.byCode(code))!['name'], 'Исправление');
    await s.setLead(null);
    expect(await s.lead(), isNull);
    await s.db.close();
  });
}
