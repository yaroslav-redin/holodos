import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'store.dart';

const _fields = [
  'uid',
  'name',
  'unit',
  'initial',
  'qty',
  'price',
  'cost',
  'place',
  'expiry',
  'hours',
  'opened',
  'kcal',
  'bought',
  'barcode',
  'brand',
  'starts',
  'duration',
  'period',
  'icon',
  'batch',
  'serial',
  'made',
  'best',
  'protein',
  'fat',
  'carbs',
];
const _event = [
  'kind',
  'qty',
  'cost',
  'energy',
  'reason',
  'stamp',
  'protein',
  'fat',
  'carbs',
];
const maxTransfer = 32 * 1024 * 1024;
const _prefix = 'HOLODOS1:';
void _check(bool ok) {
  if (!ok) {
    throw const FormatException(
      'Копия повреждена или имеет неизвестный формат.',
    );
  }
}

class Parcel {
  final Row lot;
  final List<Row> events;
  Parcel(this.lot, this.events);
  String get uid => lot['uid'];
  List<Object> pack() => [
    [for (final k in _fields) lot[k]],
    [
      for (final e in events) [for (final k in _event) e[k]],
    ],
  ];
  void validate() {
    final r = lot;
    bool natural(dynamic v) => v is int && v >= 0 && v <= 100000000000000;
    bool number(dynamic v) => v == null || v is num && v.isFinite && v >= 0;
    bool stamp(dynamic v) => v is String && DateTime.tryParse(v) != null;
    bool date(dynamic v) {
      if (v == null) return true;
      if (!stamp(v)) return false;
      final d = DateTime.parse(v);
      return d.year >= 1900 &&
          d.year <= 2500 &&
          (day(d) == v || d.toIso8601String().substring(0, 16) == v);
    }

    for (final key in [
      'uid',
      'name',
      'brand',
      'barcode',
      'icon',
      'serial',
      'batch',
      'period',
    ]) {
      final v = r[key];
      _check(v == null || v is String && v.length <= 4096);
    }
    _check(r['uid'] is String && RegExp(r'^[a-f0-9]{32}$').hasMatch(uid));
    _check(
      r['name'] is String &&
          r['name'].trim().isNotEmpty &&
          units.containsKey(r['unit']) &&
          places.contains(r['place']),
    );
    _check(
      natural(r['initial']) &&
          r['initial'] > 0 &&
          natural(r['qty']) &&
          r['qty'] <= r['initial'],
    );
    _check(
      r['price'] == null
          ? r['cost'] == null
          : natural(r['price']) &&
                natural(r['cost']) &&
                r['cost'] <= r['price'],
    );
    _check(
      macros.keys.every(
            (key) =>
                r[key] == null ||
                number(r[key]) &&
                    foodValue(r[key], key, piece: r['unit'] == 'шт.') != null,
          ) &&
          number(r['kcal']) &&
          stamp(r['bought']) &&
          (r['opened'] == null || stamp(r['opened'])),
    );
    _check(
      r['hours'] == null ||
          natural(r['hours']) && r['hours'] > 0 && r['hours'] <= 876000,
    );
    for (final key in ['starts', 'expiry', 'made', 'best']) {
      _check(date(r[key]));
    }
    if (r['starts'] != null) {
      _check(
        natural(r['duration']) &&
            r['duration'] > 0 &&
            r['duration'] <= 36525 &&
            ['дней', 'месяцев', 'лет'].contains(r['period']),
      );
      _check(
        calculateExpiry(r['starts'], r['duration'], r['period']) == r['expiry'],
      );
    }
    int used = 0, spent = 0;
    for (final e in events) {
      _check(
        ['eat', 'loss'].contains(e['kind']) &&
            natural(e['qty']) &&
            e['qty'] > 0 &&
            stamp(e['stamp']) &&
            macros.keys.every((key) => number(e[key])) &&
            number(e['energy']),
      );
      _check(
        e['reason'] == null ||
            e['reason'] is String && e['reason'].length <= 4096,
      );
      _check(r['price'] == null ? e['cost'] == null : natural(e['cost']));
      used += e['qty'] as int;
      spent += (e['cost'] ?? 0) as int;
      _check(used <= r['initial'] && spent <= (r['price'] ?? 0));
    }
    _check(
      used + r['qty'] == r['initial'] &&
          spent + (r['cost'] ?? 0) == (r['price'] ?? 0),
    );
  }
}

Future<List<Parcel>> _read(DatabaseExecutor db, bool history) async {
  final groups = <int, List<Row>>{};
  for (final e in await db.query('events', where: 'undone=0', orderBy: 'id')) {
    (groups[e['lot'] as int] ??= []).add({for (final k in _event) k: e[k]});
  }
  return [
    for (final r in await db.query(
      'lots',
      where: history ? null : 'qty>0',
      orderBy: 'id',
    ))
      Parcel({for (final k in _fields) k: r[k]}, groups[r['id']] ?? []),
  ];
}

class FridgeCopy {
  final List<Parcel> items;
  final Map<String, Uint8List> photos;
  final DateTime created;
  FridgeCopy(this.items, this.photos, this.created);
  static Future<FridgeCopy> capture(
    Store store, {
    bool history = false,
    bool images = false,
  }) => store.db.transaction((t) async {
    final items = await _read(t, history);
    final codes = items.map((e) => e.lot['barcode']).toSet();
    final photos = <String, Uint8List>{};
    if (images) {
      for (final p in await t.query('photos')) {
        if (codes.contains(p['code'])) {
          photos[p['code'] as String] = p['bytes'] as Uint8List;
        }
      }
    }
    return FridgeCopy(items, photos, store.now().toUtc());
  });

  String encode() {
    final bytes = utf8.encode(
      jsonEncode([
        created.toIso8601String(),
        items.map((e) => e.pack()).toList(),
        photos.map((k, v) => MapEntry(k, base64Encode(v))),
      ]),
    );
    if (bytes.length > maxTransfer) {
      throw const FormatException(
        'Копия слишком большая. Отключите фото или историю.',
      );
    }
    final compressed = gzip.encode(bytes);
    return _prefix +
        base64Url.encode([...sha256.convert(compressed).bytes, ...compressed]);
  }

  static Future<FridgeCopy> decode(String text) async {
    try {
      _check(text.length <= maxTransfer * 2);
      final clean = text.trim().replaceAll(RegExp(r'\s+'), '');
      _check(clean.startsWith(_prefix));
      final raw = base64Url.decode(clean.substring(_prefix.length));
      final zipped = Uint8List.sublistView(raw, 32);
      _check(
        sha256.convert(zipped).toString() ==
            Digest(raw.sublist(0, 32)).toString(),
      );
      final bytes = BytesBuilder(copy: false);
      await for (final block in gzip.decoder.bind(Stream.value(zipped))) {
        _check(bytes.length + block.length <= maxTransfer);
        bytes.add(block);
      }
      final root = jsonDecode(utf8.decode(bytes.takeBytes()));
      _check(
        root is List &&
            root.length == 3 &&
            root[1] is List &&
            root[1].length <= 20000 &&
            root[2] is Map,
      );
      final items = <Parcel>[];
      final seen = <String>{};
      Row unpack(List<String> fields, dynamic values) {
        // Older HOLODOS1 exports predate the three optional nutrient columns.
        if (values is List && values.length == fields.length - 3) {
          values = [...values, null, null, null];
        }
        _check(values is List && fields.length == values.length);
        return Map<String, dynamic>.fromIterables(fields, values);
      }

      for (final pair in root[1]) {
        _check(pair is List && pair.length == 2 && pair[1] is List);
        final p = Parcel(unpack(_fields, pair[0]), [
          for (final e in pair[1]) unpack(_event, e),
        ]);
        p.validate();
        _check(seen.add(p.uid));
        items.add(p);
      }
      final codes = items.map((e) => e.lot['barcode']).toSet();
      final photos = <String, Uint8List>{};
      for (final e in (root[2] as Map).entries) {
        _check(
          codes.contains(e.key) &&
              e.value is String &&
              e.value.length <= 2000000,
        );
        photos[e.key] = base64Decode(e.value);
      }
      return FridgeCopy(items, photos, DateTime.parse(root[0]));
    } catch (_) {
      throw const FormatException(
        'Не удалось прочитать копию Холодоса. Скопируйте весь текст или выберите исходный файл.',
      );
    }
  }

  Future<ImportPlan> preview(Store s) => s.db.transaction((t) async {
    final local = {for (final p in await _read(t, true)) p.uid: p};
    final added = <Parcel>[], changed = <Parcel>[];
    for (final p in items) {
      final prev = local[p.uid];
      if (prev == null) {
        added.add(p);
      } else if (jsonEncode(prev.pack()) != jsonEncode(p.pack())) {
        changed.add(p);
      }
    }
    final known = (await t.query(
      'photos',
      columns: ['code'],
    )).map((r) => r['code']).toSet();
    return ImportPlan(
      this,
      added,
      changed,
      photos.keys.where((k) => !known.contains(k)).toList(),
    );
  });
}

class ImportPlan {
  final FridgeCopy copy;
  final List<Parcel> added, changed;
  final List<String> missingPhotos;
  ImportPlan(this.copy, this.added, this.changed, this.missingPhotos);

  Future<void> apply(Store store, {bool update = false}) =>
      store.db.transaction((t) async {
        for (final p in [...added, if (update) ...changed]) {
          final id = await t.query(
            'lots',
            columns: ['id'],
            where: 'uid=?',
            whereArgs: [p.uid],
          );
          int lot;
          if (id.isEmpty) {
            lot = await t.insert('lots', p.lot);
          } else {
            if (!update || !changed.contains(p)) continue;
            lot = id.single['id'] as int;
            await t.delete('events', where: 'lot=?', whereArgs: [lot]);
            await t.update('lots', p.lot, where: 'id=?', whereArgs: [lot]);
          }
          for (final e in p.events) {
            await t.insert('events', {...e, 'lot': lot});
          }
        }
        for (final code in missingPhotos) {
          await t.insert('photos', {
            'code': code,
            'bytes': copy.photos[code],
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      });
}
