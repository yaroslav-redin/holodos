import 'package:sqflite_common_ffi/sqflite_ffi.dart';

typedef Row = Map<String, dynamic>;
const units = {'г': 1000, 'кг': 1000000, 'мл': 1000, 'л': 1000000, 'шт.': 1};
const places = [
  'Морозилка',
  'Верхняя полка',
  'Нижняя полка',
  'Овощной ящик',
  'Дверца',
  'Шкаф',
];
int? parse(String s, int scale) {
  final parts = s.trim().replaceAll(',', '.').split('.');
  if (parts.length > 2 || parts.any((p) => !RegExp(r'^\d+$').hasMatch(p))) {
    return null;
  }
  final decimals = scale.toString().length - 1;
  final tail = parts.length == 2 ? parts.last : '';
  if (tail.length > decimals) return null;
  final n = int.tryParse(parts.first + tail.padRight(decimals, '0'));
  return n != null && n <= 1000000000000 ? n : null;
}

String amount(int n, String u) {
  if (n % 1000000 != 0) {
    if (u == 'л') u = 'мл';
    if (u == 'кг') u = 'г';
  }
  return '${(n / units[u]!).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',')} $u';
}

String money(int? n) => n == null
    ? '—'
    : '${(n / 100).toStringAsFixed(2).replaceFirst('.00', '').replaceAll('.', ',')} ₽';
const months = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];
String readable(DateTime d, {bool time = false}) {
  const names = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];
  final date = '${d.day} ${names[d.month - 1]} ${d.year}';
  return time ? '$date, ${d.toString().substring(11, 16)}' : date;
}

String displayDate(String? iso) => iso == null
    ? 'Выбрать дату'
    : readable(DateTime.parse(iso), time: iso.contains('T'));
String day(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime? limit(Row r) {
  final date = r['expiry'] == null ? null : DateTime.parse(r['expiry']);
  final end = date == null
      ? null
      : r['expiry'].toString().contains('T')
      ? date
      : DateTime(date.year, date.month, date.day + 1);
  if (r['opened'] == null || r['hours'] == null) return end;
  final opened = DateTime.parse(
    r['opened'],
  ).add(Duration(hours: r['hours'])).toLocal();
  return end == null || opened.isBefore(end) ? opened : end;
}

int? remainingDays(Row r, DateTime now) {
  final end = limit(r);
  if (end == null) return null;
  if (!end.isAfter(now)) return -1;
  final d = end.subtract(const Duration(microseconds: 1));
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
}

String dayLabel(int days) {
  if (days < 0) return 'Истёк';
  if (days == 0) return 'Сегодня';
  final unit = days % 100 >= 11 && days % 100 <= 14
      ? 'дней'
      : days % 10 == 1
      ? 'день'
      : days % 10 >= 2 && days % 10 <= 4
      ? 'дня'
      : 'дней';
  return '$days $unit';
}

String status(Row r, DateTime now) {
  final days = remainingDays(r, now);
  if (days == null) return 'Неизвестно';
  if (days == 1) return 'Завтра';
  return days > 3 ? 'В запасе' : dayLabel(days);
}

String calculateExpiry(String start, int n, String period) {
  final d = DateTime.parse(start);
  if (n <= 0) throw ArgumentError();
  if (period == 'дней') return day(DateTime(d.year, d.month, d.day + n));
  final m = d.month + n * (period == 'лет' ? 12 : 1);
  final last = DateTime(d.year, m + 1, 0).day;
  return day(DateTime(d.year, m, d.day.clamp(1, last)));
}

const macros = {'protein': 'Белки', 'fat': 'Жиры', 'carbs': 'Углеводы'};
const nutrients = {'kcal': 'Калорийность', ...macros};
String foodBasis(String unit) => unit == 'шт.'
    ? '1 шт.'
    : ['л', 'мл'].contains(unit)
    ? '100 мл'
    : '100 г';
double? portionValue(Row lot, String key, int qty) {
  final v = lot[key] as num?;
  return v == null ? null : v * qty / (lot['unit'] == 'шт.' ? 1 : 100000);
}

String nutrientText(num value) => value
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');
String macroSummary(Row row, {int? qty}) => [
  for (final key in macros.keys)
    if (row[key] != null)
      '${macros[key]![0]} ${nutrientText(qty == null ? row[key] : portionValue(row, key, qty)!)} г',
].join('  ·  ');
double? foodValue(dynamic raw, String key, {bool piece = false}) {
  final v = double.tryParse(raw.toString().trim().replaceAll(',', '.'));
  if (v == null ||
      !v.isFinite ||
      v < 0 ||
      v > (key == 'kcal' || piece ? 1000000 : 100)) {
    return null;
  }
  return double.parse(v.toStringAsFixed(4));
}

class Store {
  final Database db;
  final DateTime Function() now;
  Store(this.db, this.now);
  static Future<Store> open(
    DatabaseFactory factory,
    String path, {
    DateTime Function() clock = DateTime.now,
  }) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 8,
        onUpgrade: upgrade,
        onConfigure: (d) => d.execute('PRAGMA foreign_keys=ON'),
        onCreate: (d, v) async {
          await d.execute(
            'CREATE TABLE lots(id INTEGER PRIMARY KEY,name TEXT,unit TEXT,initial INTEGER,qty INTEGER CHECK(qty>=0),price INTEGER,cost INTEGER,place TEXT,expiry TEXT,hours INTEGER,opened TEXT,kcal REAL,bought TEXT)',
          );
          await d.execute(
            'CREATE TABLE events(id INTEGER PRIMARY KEY,lot INTEGER REFERENCES lots(id),kind TEXT,qty INTEGER,cost INTEGER,energy REAL,reason TEXT,stamp TEXT,undone INTEGER DEFAULT 0)',
          );
          await upgrade(d, 1, v);
        },
      ),
    );
    return Store(db, clock);
  }

  static Future<void> upgrade(Database d, int from, int to) async {
    if (from < 8 && to >= 8) {
      for (final key in macros.keys) {
        await d.execute('ALTER TABLE lots ADD COLUMN $key REAL');
        await d.execute('ALTER TABLE events ADD COLUMN $key REAL');
      }
    }
    if (from < 7 && to >= 7) {
      await d.execute('ALTER TABLE lots ADD COLUMN uid TEXT');
      await d.execute('UPDATE lots SET uid=lower(hex(randomblob(16)))');
      await d.execute('CREATE UNIQUE INDEX lot_uid ON lots(uid)');
      await d.execute(
        'CREATE TRIGGER lot_identity AFTER INSERT ON lots WHEN NEW.uid IS NULL BEGIN UPDATE lots SET uid=lower(hex(randomblob(16))) WHERE id=NEW.id; END',
      );
    }
    if (from < 6 && to >= 6) {
      await d.execute(
        'CREATE TABLE photos(code TEXT PRIMARY KEY, bytes BLOB NOT NULL)',
      );
      await d.execute(
        'CREATE TABLE display_mode(id INTEGER PRIMARY KEY, photos INTEGER NOT NULL)',
      );
      for (final field in ['batch', 'serial', 'made', 'best']) {
        await d.execute('ALTER TABLE lots ADD COLUMN $field TEXT');
      }
    }
    if (from < 5 && to >= 5) {
      await d.execute(
        'CREATE TABLE appearance(id INTEGER PRIMARY KEY, accent INTEGER, dark INTEGER)',
      );
    }
    if (from < 4 && to >= 4) {
      await d.execute('ALTER TABLE lots ADD COLUMN icon TEXT');
    }
    if (from < 3 && to >= 3) {
      await d.execute('ALTER TABLE lots ADD COLUMN starts TEXT');
      await d.execute('ALTER TABLE lots ADD COLUMN duration INTEGER');
      await d.execute('ALTER TABLE lots ADD COLUMN period TEXT');
    }
    if (from < 2) {
      await d.execute('ALTER TABLE lots ADD COLUMN barcode TEXT');
      await d.execute('ALTER TABLE lots ADD COLUMN brand TEXT');
      await d.execute('CREATE INDEX codes ON lots(barcode,id)');
      await d.execute(
        'CREATE TABLE preferences(id INTEGER PRIMARY KEY, days INTEGER NOT NULL)',
      );
    }
  }

  Future<Row?> byCode(String code) async {
    final results = await db.rawQuery(
      'SELECT lots.*,photos.bytes AS image FROM lots LEFT JOIN photos ON photos.code=lots.barcode WHERE barcode=? ORDER BY lots.id DESC LIMIT 1',
      [code],
    );
    if (results.isEmpty) return null;
    return Map<String, dynamic>.from(results.first)..removeWhere(
      (k, v) => [
        'uid',
        'batch',
        'made',
        'best',
        'serial',
        'expiry',
        'starts',
        'duration',
        'period',
        'opened',
      ].contains(k),
    );
  }

  Future<Row> withPhoto(Transaction t, Row fields) async {
    final values = Map<String, dynamic>.of(fields);
    final bytes = values.remove('image');
    if (bytes != null && values['barcode'] != null) {
      await t.insert('photos', {
        'code': values['barcode'],
        'bytes': bytes,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    return values;
  }

  Future<int?> lead() async =>
      (await db.query('preferences')).firstOrNull?['days'] as int?;
  Future<void> setLead(int? days) async {
    if (days == null) {
      await db.delete('preferences');
    } else {
      await db.insert('preferences', {
        'id': 1,
        'days': days,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> add(Row data, {int count = 1}) async {
    final int? price = data['price'];
    if (data['qty'] <= 0 || count < 1 || count > 100) throw ArgumentError();
    await db.transaction((t) async {
      final clean = await withPhoto(t, data);
      for (int i = 0; i < count; i++) {
        final part = price == null
            ? null
            : price ~/ count + (i < price % count ? 1 : 0);
        await t.insert('lots', {
          ...clean,
          'initial': data['qty'],
          'price': part,
          'cost': part,
          'bought': now().toUtc().toIso8601String(),
        });
      }
    });
  }

  Future<void> edit(int id, Row changes) => db.transaction((t) async {
    final r = (await t.query('lots', where: 'id=?', whereArgs: [id])).single;
    final int used = (r['initial'] as int) - (r['qty'] as int);
    final int initial = changes['qty'];
    final int? price = changes['price'] as int?;
    final spent = (r['price'] as int? ?? 0) - (r['cost'] as int? ?? 0);
    if (initial <= used) {
      throw StateError('Количество должно превышать уже списанное');
    }
    if (used > 0) {
      if (changes['unit'] != r['unit']) {
        throw StateError('После списания единицу менять нельзя');
      }
      if ((price == null) != (r['price'] == null) ||
          price != null && price < spent) {
        throw StateError('Проверьте цену с учётом уже списанной суммы');
      }
    }
    await t.update(
      'lots',
      {
        ...await withPhoto(t, changes),
        'initial': initial,
        'qty': initial - used,
        'cost': price == null ? null : price - spent,
      },
      where: 'id=?',
      whereArgs: [id],
    );
  });
  Future<int> take(int id, int n, String kind, [String? reason]) =>
      db.transaction((t) async {
        final r = (await t.query(
          'lots',
          where: 'id=?',
          whereArgs: [id],
        )).single;
        final int q = r['qty'] as int;
        if (n <= 0 || n > q) throw StateError('Проверьте остаток');
        final int? c = r['cost'] as int?;
        final part = c == null
            ? null
            : ((BigInt.from(c) * BigInt.from(n) + BigInt.from(q ~/ 2)) ~/
                      BigInt.from(q))
                  .toInt();
        await t.update(
          'lots',
          {'qty': q - n, 'cost': c == null ? null : c - part!},
          where: 'id=?',
          whereArgs: [id],
        );
        return t.insert('events', {
          'lot': id,
          'kind': kind,
          'qty': n,
          'cost': part,
          'energy': portionValue(r, 'kcal', n),
          for (final key in macros.keys) key: portionValue(r, key, n),
          'reason': reason,
          'stamp': now().toUtc().toIso8601String(),
        });
      });
  Future<void> eraseLot(int id) => db.transaction((t) async {
    final row = (await t.query(
      'lots',
      columns: ['barcode'],
      where: 'id=?',
      whereArgs: [id],
    )).single;
    await t.delete('events', where: 'lot=?', whereArgs: [id]);
    await t.delete('lots', where: 'id=?', whereArgs: [id]);
    if (row['barcode'] != null) {
      await t.rawDelete(
        'DELETE FROM photos WHERE code=? AND NOT EXISTS (SELECT 1 FROM lots WHERE barcode=photos.code)',
        [row['barcode']],
      );
    }
  });
  Future<void> undo(int id) => db.transaction((t) async {
    final rows = await t.query(
      'events',
      where: 'id=? AND undone=0',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final r = rows.single;
    await t.rawUpdate('UPDATE lots SET qty=qty+?,cost=cost+? WHERE id=?', [
      r['qty'],
      r['cost'],
      r['lot'],
    ]);
    await t.rawUpdate('UPDATE events SET undone=1 WHERE id=?', [id]);
  });
}
