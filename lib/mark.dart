import 'store.dart';

String? gsDate(String raw, {bool end = false}) {
  if (!RegExp(r'^\d{6}$').hasMatch(raw)) return null;
  final year = 2000 + int.parse(raw.substring(0, 2)),
      month = int.parse(raw.substring(2, 4)),
      d = int.parse(raw.substring(4));
  if (month < 1 ||
      month > 12 ||
      d > DateTime(year, month + 1, 0).day ||
      d == 0 && !end) {
    return null;
  }
  return day(d == 0 ? DateTime(year, month + 1, 0) : DateTime(year, month, d));
}

// Variable length fields must end with GS. Never search inside a serial number.
Row? parseMark(String raw) {
  var text = raw
      .replaceFirst(RegExp(r'^\]d2'), '')
      .replaceFirst(RegExp(r'^\x1d'), '');
  if (text.startsWith('(01)')) {
    text = text
        .replaceAllMapped(
          RegExp(r'\((01|10|11|15|17|21|73|7003|91|92|93)\)'),
          (m) => '\x1d${m[1]}',
        )
        .substring(1);
  }
  if (!RegExp(r'^01\d{14}').hasMatch(text)) return null;
  final gtin = text.substring(2, 16);
  var sum = 0;
  for (int i = 0; i < 14; i++) {
    sum += int.parse(gtin[i]) * (i.isEven ? 3 : 1);
  }
  if (sum % 10 != 0 || gtin == '00000000000000') return null;
  final data = <String, dynamic>{
    'barcode': gtin.startsWith('0') ? gtin.substring(1) : gtin,
    'matrix': true,
  };
  int i = 16;
  while (i + 2 <= text.length) {
    if (text[i] == '\x1d') {
      i++;
      continue;
    }
    if (text.startsWith('7003', i) || text.startsWith('73', i)) {
      i += text.startsWith('7003', i) ? 4 : 2;
      if (i + 10 > text.length) break;
      final stamp = text.substring(i, i + 10);
      if (!RegExp(r'^\d{10}$').hasMatch(stamp)) break;
      final date = gsDate(stamp.substring(0, 6));
      final hh = stamp.substring(6, 8), mm = stamp.substring(8);
      if (date != null && int.parse(hh) < 24 && int.parse(mm) < 60) {
        data['expiry'] = '${date}T$hh:$mm';
      }
      i += 10;
      continue;
    }
    final ai = text.substring(i, i + 2);
    i += 2;
    if (['11', '15', '17'].contains(ai)) {
      if (i + 6 > text.length) break;
      final date = gsDate(text.substring(i, i + 6), end: ai != '11');
      i += 6;
      if (date != null) {
        data[ai == '11'
                ? 'made'
                : ai == '15'
                ? 'best'
                : 'expiry'] =
            date;
      }
    } else if (['21', '10', '91', '92', '93'].contains(ai)) {
      final separator = text.indexOf('\x1d', i);
      final value = text.substring(i, separator < 0 ? text.length : separator);
      if (value.isNotEmpty &&
          value.length <= 20 &&
          (ai == '10' || ai == '21')) {
        data[ai == '10' ? 'batch' : 'serial'] = value;
      }
      if (separator < 0) break;
      i = separator + 1;
    } else {
      break;
    }
  }
  return data;
}

List<String> labelDates(String text) {
  final dates = <String>{};
  final pattern = RegExp(
    r'(?<!\d)(\d{1,2})\s*[./-]\s*(\d{1,2})\s*[./-]\s*((?:20)?\d{2})(?!\d)',
  );
  for (final match in pattern.allMatches(text)) {
    final year = match[3]!;
    final iso = gsDate(
      year.substring(year.length - 2) +
          match[2]!.padLeft(2, '0') +
          match[1]!.padLeft(2, '0'),
    );
    if (iso != null) dates.add(iso);
  }
  return dates.toList();
}

String markInfo(Row r) => [
  if (r['batch'] != null) "Партия · ${r['batch']}",
  if (r['serial'] != null) "Серийный номер · ${r['serial']}",
  if (r['made'] != null) "Произведено · ${displayDate(r['made'])}",
  if (r['best'] != null) "Лучше употребить до · ${displayDate(r['best'])}",
].join('\n');
