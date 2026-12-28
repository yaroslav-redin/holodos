import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:sqlite3/sqlite3.dart';
import 'visual.dart';

const catalogSource = 'Офлайн-база · aioke/barcodes';
final catalog = OfflineCatalog();

class OfflineCatalog extends ChangeNotifier {
  static const url =
      'https://raw.githubusercontent.com/aioke/barcodes/73362e77f551f675446cfd954ed399790a12199f/barcodes_db.zip';
  static const bytes = 69721289;
  String? directory;
  bool busy = false, installed = false;
  String? error;
  String status = '';
  double? progress;
  File get file => File('$directory/aioke.db');

  Future<void> init(String dir) async {
    directory = dir;
    installed = await file.exists();
    for (final suffix in ['.zip', '.part', '.part-journal']) {
      final temp = File('${file.path}$suffix');
      try {
        if (await temp.exists()) await temp.delete();
      } on FileSystemException {
        /* Retry on installation. */
      }
    }
  }

  Future<void> change({Stream<List<int>>? stream}) async {
    if (busy || directory == null) return;
    busy = true;
    error = null;
    progress = null;
    status = installed ? 'Удаление…' : 'Подключение к GitHub…';
    notifyListeners();
    final path = file.path;
    final zip = File('$path.zip');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      if (installed) {
        await file.delete();
        installed = false;
        return;
      }
      if (stream == null) {
        final req = await client.getUrl(Uri.parse(url));
        final res = await req.close().timeout(const Duration(seconds: 30));
        if (res.statusCode != 200) throw const HttpException('GitHub');
        stream = res;
      }
      var count = 0;
      final sink = zip.openWrite();
      try {
        await sink.addStream(
          stream.timeout(const Duration(seconds: 30)).map((chunk) {
            count += chunk.length;
            if (count > bytes) throw const FormatException();
            if (progress == null || count / bytes - progress! >= 0.01) {
              progress = count / bytes;
              status = 'Скачивание · ${(progress! * 100).floor()} %';
              notifyListeners();
            }
            return chunk;
          }),
        );
      } finally {
        await sink.close();
      }
      if (count != bytes) throw const FormatException();
      progress = null;
      status = 'Проверка, распаковка и создание индекса…';
      notifyListeners();
      await Isolate.run(() => installCatalog(path));
      installed = true;
    } on FormatException {
      error = 'Архив повреждён или загружен не полностью. Повторите загрузку.';
    } on FileSystemException {
      error = 'Не удалось изменить файлы базы. Проверьте свободное место.';
    } on SqliteException {
      error = 'Не удалось создать индекс. Проверьте свободное место.';
    } catch (_) {
      error =
          'Не удалось установить базу. Проверьте доступ к GitHub и повторите.';
    } finally {
      client.close(force: true);
      for (final f in [zip, File('$path.part'), File('$path.part-journal')]) {
        try {
          if (await f.exists()) await f.delete();
        } on FileSystemException {
          /* Clean on next launch. */
        }
      }
      busy = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> find(String code) async {
    if (!installed || busy) return null;
    final path = file.path;
    try {
      return await Isolate.run(() => readCatalog(path, code));
    } catch (_) {
      error = 'Ошибка чтения. Удалите и скачайте базу заново.';
      notifyListeners();
      return null;
    }
  }
}

Future<void> installCatalog(String path) async {
  final zip = File('$path.zip');
  final part = File('$path.part');
  if ((await sha256.bind(zip.openRead()).first).toString() !=
      '2d7e6b68b931121691ae16588516797154ca3d6169ce459868f6c628c53c1769') {
    throw const FormatException();
  }
  // Only the pinned ZIP above: first entry barcodes.db, 30-byte header + 11-byte name.
  await zip
      .openRead(41, 41 + 69720215)
      .transform(ZLibDecoder(raw: true))
      .pipe(part.openWrite());
  if ((await sha256.bind(part.openRead()).first).toString() !=
      'b35b96259cf2662bf6517faa550145525701b773e4eb6075404a02f5989c2d9a') {
    throw const FormatException();
  }
  await zip.delete();
  final db = sqlite3.open(part.path);
  try {
    db.execute('CREATE INDEX code_index ON Barcodes(Barcode)');
  } finally {
    db.dispose();
  }
  await part.rename(path);
}

Map<String, dynamic>? readCatalog(String path, String code) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    for (final value in {
      code,
      if (code.length == 14 && code.startsWith('0')) code.substring(1),
    }) {
      final rows = db.select(
        'SELECT Name,Vendor FROM Barcodes WHERE Barcode=? LIMIT 1',
        [value],
      );
      if (rows.isEmpty) continue;
      final row = rows.first;
      final name = (row['Name'] as String).trim();
      final brand = (row['Vendor'] as String?)?.trim();
      if (name.isNotEmpty) {
        return {
          'barcode': code,
          'name': name.endsWith(' $value')
              ? name.substring(0, name.length - value.length).trim()
              : name,
          'brand': brand,
          'offline': true,
        };
      }
    }
    return null;
  } finally {
    db.dispose();
  }
}

class CatalogPanel extends StatelessWidget {
  const CatalogPanel({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: catalog,
    builder: (context, _) => GroupPanel(
      'Офлайн-база товаров',
      Icons.storage_rounded,
      [
        const Text('Российский рынок · 2021–2022 · 1,8 млн товаров'),
        const SizedBox(height: 6),
        const Text(
          'Если Open Food Facts недоступен или не нашёл товар, ищем название и производителя по штрихкоду. Без фото и КБЖУ.',
        ),
        const SizedBox(height: 8),
        Text(
          catalog.installed
              ? 'Установлено · aioke/barcodes'
              : 'GitHub · aioke/barcodes · архив 70 МБ\nДля установки освободите около 600 МБ.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        if (catalog.busy) ...[
          LinearProgressIndicator(value: catalog.progress),
          Text(catalog.status),
        ] else if (catalog.installed)
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: const Text('Удалить базу'),
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Удалить офлайн-базу?'),
                  content: const Text(
                    'Продукты и история останутся на устройстве.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Отмена'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Удалить'),
                    ),
                  ],
                ),
              );
              if (yes == true) await catalog.change();
            },
          )
        else
          FilledButton.icon(
            onPressed: () => catalog.change(),
            icon: const Icon(Icons.download),
            label: const Text('Скачать базу'),
          ),
        if (catalog.error != null)
          Text(
            catalog.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
  );
}
