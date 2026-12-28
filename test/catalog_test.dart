import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/catalog.dart';
import 'package:fridge_graveyard/barcode.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('holodos');
    await catalog.init(dir.path);
  });
  tearDown(() async {
    await dir.delete(recursive: true);
  });
  test('Недокачанный файл не устанавливается', () async {
    await catalog.change(stream: Stream.value([1, 2]));
    expect(catalog.error, isNotNull);
    expect(catalog.installed, isFalse);
    expect(dir.listSync(), isEmpty);
  });
  test('Приоритет OFF, поиск при 404 и обрыве сети, удаление', () async {
    final db = sqlite3.open(catalog.file.path);
    db.execute("CREATE TABLE Barcodes(Barcode TEXT, Name TEXT, Vendor TEXT)");
    db.execute(
      "INSERT INTO Barcodes VALUES('4601662000023','Молоко','Parmalat')",
    );
    db.dispose();
    await catalog.init(dir.path);
    const code = '4601662000023';
    final online = await lookupWithFallback(
      code,
      MockClient(
        (_) async => http.Response('{"product":{"product_name":"Milk"}}', 200),
      ),
    );
    expect(online['name'], 'Milk');
    for (final client in [
      MockClient((_) async => http.Response('', 404)),
      MockClient((_) async => throw const SocketException('offline')),
    ]) {
      final p = await lookupWithFallback(code, client);
      expect(p['name'], 'Молоко');
      expect(p['brand'], 'Parmalat');
      expect(p['offline'], true);
    }
    expect(await catalog.find('12345678'), isNull);
    await catalog.change();
    expect(await catalog.find(code), isNull);
    expect(catalog.file.existsSync(), false);
  });
  const archive = String.fromEnvironment('CATALOG_ZIP');
  if (archive.isNotEmpty) {
    test(
      'Установка полного архива и реальный запрос',
      () async {
        await catalog.change(stream: File(archive).openRead());
        expect(catalog.error, isNull);
        final p = await catalog.find('4601662000023');
        expect(p?['name'], contains('Parmalat'));
        printOnFailure('${catalog.file.lengthSync()} bytes · $p');
        await catalog.change();
        expect(dir.listSync(), isEmpty);
      },
      timeout: const Timeout(Duration(minutes: 8)),
    );
  }
}
