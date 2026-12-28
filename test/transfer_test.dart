import 'dart:io';
import 'package:flutter/material.dart' hide Row;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart';
import 'package:fridge_graveyard/transfer.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final factory = databaseFactoryFfiNoIsolate;
  Future<Store> open(String name) async {
    final dir = await Directory.systemTemp.createTemp('holodos-test');
    final s = await Store.open(factory, '${dir.path}/$name.db');
    addTearDown(() async {
      await s.db.close();
      await dir.delete(recursive: true);
    });
    return s;
  }

  final milk = {
    'name': 'Молоко',
    'unit': 'мл',
    'qty': 900000,
    'price': 12500,
    'place': places[1],
    'barcode': '12345678',
    'expiry': '2026-12-25',
    'icon': 'Молоко',
    'brand': 'Ферма',
    'starts': '2026-12-15',
    'duration': 10,
    'period': 'дней',
    'batch': 'АБ123',
    'hours': 24,
  };
  Future<FridgeCopy> roundtrip(
    Store s, {
    bool images = false,
    bool history = false,
  }) async {
    final text = (await FridgeCopy.capture(
      s,
      images: images,
      history: history,
    )).encode();
    return FridgeCopy.decode('  $text\n');
  }

  test(
    'Переход с версии 6 присваивает идентификаторы старым и новым партиям',
    () async {
      final db = await factory.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await db.execute('CREATE TABLE lots(id INTEGER PRIMARY KEY,name TEXT)');
      await db.insert('lots', {'name': 'Сыр'});
      await Store.upgrade(db, 6, 7);
      await db.insert('lots', {'name': 'Сыр'});
      final keys = (await db.query('lots')).map((r) => r['uid']).toSet();
      expect(keys, hasLength(2));
      expect(keys, isNot(contains(null)));
    },
  );
  test('Перенос разных упаковок, списаний и фото без дублей', () async {
    final a = await open('phone'), b = await open('pc');
    await a.add({
      ...milk,
      'image': Uint8List.fromList([1, 2, 3]),
    }, count: 2);
    await b.add({...milk, 'name': 'Местный товар'});
    await a.take(1, 100000, 'eat');
    final copy = await roundtrip(a);
    expect(copy.photos, isEmpty);
    final plan = await copy.preview(b);
    expect(plan.added, hasLength(2));
    await plan.apply(b);
    expect(await b.db.query('lots'), hasLength(3));
    final local = await b.db.query('lots', where: 'id=2');
    expect(local.single['qty'], 800000);
    expect(local.single['batch'], 'АБ123');
    expect((await b.db.query('events')).single['lot'], 2);
    final again = await (await roundtrip(a, images: true)).preview(b);
    expect(again.added, isEmpty);
    expect(again.changed, isEmpty);
    expect(again.missingPhotos, hasLength(1));
    await again.apply(b);
    expect((await b.db.query('photos')).single['bytes'], [1, 2, 3]);
    expect((await copy.preview(b)).added, isEmpty);
    expect((await roundtrip(b)).items, hasLength(3));
  });
  test('Изменения только по выбору, законченные упаковки по запросу', () async {
    final a = await open('phone'), b = await open('pc');
    await a.add(milk);
    await (await (await roundtrip(a)).preview(b)).apply(b);
    await a.take(1, 900000, 'loss', 'Порча');
    expect((await roundtrip(a)).items, isEmpty);
    final plan = await (await roundtrip(a, history: true)).preview(b);
    expect(plan.changed, hasLength(1));
    await plan.apply(b);
    expect((await b.db.query('lots')).single['qty'], 900000);
    await plan.apply(b, update: true);
    expect((await b.db.query('lots')).single['qty'], 0);
    expect((await b.db.query('events')).single['reason'], 'Порча');
    expect(
      (await (await roundtrip(b, history: true)).preview(a)).changed,
      isEmpty,
    );
  });
  test('Обрыв, чужой формат и невозможный остаток', () async {
    final a = await open('phone');
    await a.add(milk);
    final data = await FridgeCopy.capture(a);
    final text = data.encode();
    await expectLater(
      FridgeCopy.decode(text.substring(0, text.length - 6)),
      throwsFormatException,
    );
    await expectLater(FridgeCopy.decode('abc'), throwsFormatException);
    data.items.first.lot['qty'] = -1;
    await expectLater(FridgeCopy.decode(data.encode()), throwsFormatException);
  });
  test('Откат всей транзакции при ошибке второй записи', () async {
    final a = await open('phone'), b = await open('pc');
    await a.add(milk, count: 2);
    final plan = await (await roundtrip(a)).preview(b);
    await b.db.execute(
      "CREATE TRIGGER stop_import BEFORE INSERT ON lots WHEN (SELECT count(*) FROM lots)>0 BEGIN SELECT raise(ABORT,'stop'); END",
    );
    await expectLater(plan.apply(b), throwsA(anything));
    expect(await b.db.query('lots'), isEmpty);
  });
  testWidgets(
    'Копирование через системный канал, предпросмотр и подтверждение',
    (t) async {
      final s = await Store.open(factory, inMemoryDatabasePath);
      addTearDown(s.db.close);
      await s.add(milk);
      String? value;
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') value = call.arguments['text'];
        if (call.method == 'Clipboard.getData') return {'text': value};
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await t.pumpWidget(Cold(s));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Перенос запасов'));
      await t.pumpAndSettle();
      Future<void> action(String label) async {
        final button = find.text(label);
        await t.ensureVisible(button);
        await t.pumpAndSettle();

        final control = t.widget<ButtonStyleButton>(
          find
              .ancestor(
                of: button,
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              )
              .first,
        );
        final dynamic invoke = control.onPressed!;
        await t.runAsync(() async {
          await invoke();
        });
        await t.pumpAndSettle();
      }

      await action('Скопировать запасы');
      expect(value, startsWith('HOLODOS1:'));
      await s.eraseLot(1);
      await action('Вставить из буфера');
      expect(find.text('Новых упаковок · 1'), findsOneWidget);
      expect(await s.db.query('lots'), isEmpty);
      await action('Импортировать');
      expect((await s.db.query('lots')).single['name'], 'Молоко');
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Переход к переносу и возврат без изменения базы', (t) async {
    final s = await Store.open(factory, inMemoryDatabasePath);
    addTearDown(s.db.close);
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Перенос запасов'));
    await t.pumpAndSettle();
    expect(find.text('Скопировать запасы'), findsOneWidget);
    expect(find.text('Вставить из буфера'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(await s.db.query('lots'), isEmpty);
  });
}
