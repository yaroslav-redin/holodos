import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/art.dart';
import 'package:fridge_graveyard/icon_catalog.dart';
import 'package:fridge_graveyard/main.dart';
import 'package:fridge_graveyard/store.dart' hide Row;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Поиск иконки не теряет фокус при появлении клавиатуры', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 720);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetViewInsets);
    String? selected;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () async {
                selected = await pickFoodIcon(c, 'Обед', null);
              },
              child: const Text('Выбор'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Выбор'));
    await t.pumpAndSettle();
    final input = find.byType(TextField);
    await t.tap(input);
    await t.pumpAndSettle();
    final before = t.widget<EditableText>(find.byType(EditableText));
    expect(before.focusNode.hasFocus, isTrue);
    t.testTextInput.enterText('кре');
    await t.pump();
    for (final bottom in [90.0, 210.0, 320.0, 0.0, 320.0]) {
      t.view.viewInsets = FakeViewPadding(bottom: bottom);
      await t.pumpAndSettle();
      final after = t.widget<EditableText>(find.byType(EditableText));
      expect(after.focusNode, same(before.focusNode));
      expect(after.focusNode.hasFocus, isTrue);
      expect(after.controller.text, 'кре');
    }
    t.testTextInput.enterText('кревет');
    await t.pumpAndSettle();
    await t.tap(find.text('Креветки'));
    await t.pumpAndSettle();
    expect(selected, 'Креветки');
  });

  test('Различаем масло и сыр в произвольном порядке слов', () {
    for (final s in [
      'масло подсолнечное',
      'ПОДСОЛНЕЧНОЕ МАСЛО',
      'Масло оливковое Extra Virgin',
      'Растительное масло 1 л',
    ]) {
      expect(foodIcon(s), 'Растительное масло');
    }
    expect(foodIcon('Масло сливочное 82,5%'), 'Сливочное масло');
    expect(foodIcon('Сыр гауда'), 'Сыр');
    expect(foodIcon('Сливки 20%'), 'Сливки');
    expect(foodIcon('фасоль красная'), 'Фасоль');
    expect(foodIcon('виноград зеленый'), 'Виноград');
    expect(foodIcon('Маслины'), 'Оливки');
    expect(foodIcon('Сырок глазированный'), 'Сырок');
  });
  test('Миграция 1.2 оставляет все прошлые покупки на авто', () async {
    final d = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await d.execute('CREATE TABLE lots(name TEXT)');
    await d.insert('lots', {'name': 'Подсолнечное масло'});
    await Store.upgrade(d, 3, 4);
    final r = (await d.query('lots')).single;
    expect(r.containsKey('icon'), isTrue);
    expect(r['icon'], isNull);
    expect(foodIcon(r['name'] as String), 'Растительное масло');
    await d.close();
  });
  testWidgets('Все изображения реально различаются', (t) async {
    await t.runAsync(() async {
      if (const bool.fromEnvironment('PREVIEW') && Platform.isWindows) {
        final loader = FontLoader('Roboto')
          ..addFont(
            File(
              'C:/Windows/Fonts/segoeui.ttf',
            ).readAsBytes().then((b) => ByteData.sublistView(b)),
          );
        await loader.load();
      }
      final sheet = ui.PictureRecorder();
      final canvas = Canvas(sheet)..drawColor(cream, BlendMode.src);
      final hashes = <int, String>{};
      int i = 0;
      for (final key in foods.keys) {
        final rec = ui.PictureRecorder();
        final painter = (sprite(key) as CustomPaint).painter!;
        painter.paint(Canvas(rec), const Size.square(64));
        final pic = rec.endRecording();
        final img = await pic.toImage(64, 64);
        final bytes = (await img.toByteData())!.buffer.asUint8List();
        final hash = Object.hashAll(bytes);
        expect(
          hashes[hash],
          isNull,
          reason: '$key совпадает с ${hashes[hash]}',
        );
        hashes[hash] = key;
        canvas.drawImage(
          img,
          Offset(8 + i % 10 * 78.0, 6 + i ~/ 10 * 76.0),
          Paint(),
        );
        img.dispose();
        pic.dispose();
        i++;
      }
      final output = sheet.endRecording();
      if (const bool.fromEnvironment('PREVIEW')) {
        final img = await output.toImage(780, ((i + 9) ~/ 10) * 76);
        await File('build/icons.png').writeAsBytes(
          (await img.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List(),
        );
        img.dispose();
      }
      output.dispose();
    });
  });
  testWidgets('Замена в карточке, повторное сканирование и сброс авто', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final s = await Store.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    await s.add({
      'name': 'Подсолнечное масло',
      'unit': 'л',
      'qty': 1000000,
      'place': places[1],
      'barcode': '0123456789012',
    });
    await t.pumpWidget(Cold(s));
    await t.pumpAndSettle();
    Future<void> press(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await press(find.byTooltip('Подсолнечное масло'));
    await press(find.text('Сменить иконку'));
    await t.enterText(find.byType(TextField), 'кревет');
    await t.pumpAndSettle();
    await press(find.text('Креветки'));
    expect((await s.byCode('0123456789012'))!['icon'], 'Креветки');
    await press(find.text('Сменить иконку'));
    await press(find.text('Авто · Растительное масло'));
    expect((await s.byCode('0123456789012'))!['icon'], isNull);
    await t.pumpWidget(const SizedBox());
    await s.db.close();
  });
}
