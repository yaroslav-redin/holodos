import 'nutrition.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'store.dart' hide Row;
import 'visual.dart';

typedef RecordMap = Map<String, dynamic>;

enum ReportTab { stock, nutrition, spending }

enum Span { today, week, month, previous, year, all, custom }

DateTimeRange? periodRange(Span span, DateTime now, DateTimeRange? custom) {
  final today = DateUtils.dateOnly(now);
  final m = now.month, y = now.year;
  if (span == Span.custom) return custom;
  if (span == Span.all) return null;
  return DateTimeRange(
    start: switch (span) {
      Span.today => today,
      Span.week => DateTime(y, m, now.day - 6),
      Span.previous => DateTime(y, m - 1),
      Span.year => DateTime(y),
      _ => DateTime(y, m),
    },
    end: span == Span.previous ? DateTime(y, m, 0) : today,
  );
}

bool inPeriod(String stamp, DateTimeRange? range) {
  if (range == null) return true;
  final date = DateUtils.dateOnly(DateTime.parse(stamp).toLocal());
  return !date.isBefore(range.start) && !date.isAfter(range.end);
}

class ReportControls extends StatelessWidget {
  final ReportTab tab;
  final Span span;
  final DateTime now;
  final DateTimeRange? range;
  final ValueChanged<ReportTab> onTab;
  final void Function(Span, DateTimeRange?) onSpan;
  const ReportControls({
    super.key,
    required this.tab,
    required this.span,
    required this.now,
    required this.range,
    required this.onTab,
    required this.onSpan,
  });
  @override
  Widget build(BuildContext context) {
    const labels = [
      'Сегодня',
      'Последние 7 дней',
      'Этот месяц',
      'Прошлый месяц',
      'Этот год',
      'Всё время',
      'Выбрать даты',
    ];
    final r = range;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<ReportTab>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 3),
          ),
          segments: [
            for (final (i, name) in ['Запасы', 'КБЖУ', 'Расходы'].indexed)
              ButtonSegment(
                value: ReportTab.values[i],
                label: FittedBox(child: Text(name)),
              ),
          ],
          selected: {tab},
          onSelectionChanged: (v) => onTab(v.single),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final choice = await showModalBottomSheet<Span>(
              context: context,
              showDragHandle: true,
              builder: (ctx) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final option in Span.values)
                      ListTile(
                        title: Text(labels[option.index]),
                        selected: span == option,
                        trailing: option == span
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () => Navigator.pop(ctx, option),
                      ),
                  ],
                ),
              ),
            );
            if (choice == null || !context.mounted) return;
            if (choice != Span.custom) {
              onSpan(choice, null);
              return;
            }
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(1900),
              lastDate: now,
              currentDate: now,
              initialDateRange: r,
              helpText: 'Период статистики',
              saveText: 'Применить',
            );
            if (picked != null && context.mounted) onSpan(choice, picked);
          },
          child: Row(
            children: [
              const Icon(Icons.date_range_outlined, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        span == Span.custom
                            ? 'Свой период'
                            : labels[span.index],
                      ),
                      if (r != null)
                        Text(
                          r.start == r.end
                              ? readable(r.start)
                              : '${readable(r.start)} – ${readable(r.end)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.expand_more),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class Dashboard extends StatelessWidget {
  final List<RecordMap> stock, purchases, eaten, losses;
  final DateTime now;
  final ReportTab tab;
  const Dashboard({
    super.key,
    required this.tab,
    required this.stock,
    required this.purchases,
    required this.eaten,
    required this.losses,
    required this.now,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme;
    final groups = <String, int>{
      'Больше недели': 0,
      '4–7 дней': 0,
      'До 3 дней': 0,
      'Срок истёк': 0,
      'Без даты': 0,
    };
    for (final lot in stock) {
      final n = remainingDays(lot, now);
      final group = n == null
          ? 'Без даты'
          : n < 0
          ? 'Срок истёк'
          : n <= 3
          ? 'До 3 дней'
          : n <= 7
          ? '4–7 дней'
          : 'Больше недели';
      groups[group] = groups[group]! + 1;
    }
    const hues = [
      Color(0xff19b682),
      Color(0xffefbf35),
      Color(0xffef734b),
      Color(0xffa75469),
      Color(0xff93a2b7),
    ];
    final names = stock
        .map((e) => e['name'].toString().trim().toLowerCase())
        .toSet();
    Widget panel(String heading, List<Widget> children) =>
        GroupPanel(heading, switch (heading) {
          'Запасы сейчас' => Icons.donut_large,
          'Где хранятся продукты' => Icons.kitchen_outlined,
          'Стоимость' => Icons.payments_outlined,
          _ => Icons.calendar_month_outlined,
        }, children);
    Widget pair(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(label)),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    Widget bar(String title, int n, int total, Color hue) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pair(title, '$n'),
        LinearProgressIndicator(
          value: total == 0 ? 0 : n / total,
          color: hue,
          backgroundColor: colors.onSurface.withAlpha(19),
          borderRadius: BorderRadius.circular(9),
          minHeight: 9,
        ),
        const SizedBox(height: 8),
      ],
    );
    String cost(List<RecordMap> rows, String key) {
      if (rows.isEmpty) return '0 ₽';
      final prices = rows.map((r) => r[key]).whereType<int>();
      if (prices.isEmpty) return 'Нет цен';
      return '${money(prices.fold<int>(0, (a, b) => a + b))}${prices.length == rows.length ? '' : ' *'}';
    }

    final known = eaten.map((e) => e['energy']).whereType<num>();
    final counts = {
      for (final p in places) p: stock.where((r) => r['place'] == p).length,
    };
    if (tab == ReportTab.nutrition) {
      return MacroPanel(eaten: eaten, stock: stock);
    }
    if (tab == ReportTab.spending) {
      final sums = <String, int>{};
      for (final p in purchases) {
        final int? price = p['price'];
        if (price != null) {
          sums.update(p['name'], (n) => n + price, ifAbsent: () => price);
        }
      }
      final sorted = sums.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final sum = sums.values.fold<int>(0, (a, b) => a + b);
      final missing = purchases.where((p) => p['price'] == null).length;
      final parts = [
        ...sorted.take(5),
        if (sorted.length > 5)
          MapEntry(
            'Остальные',
            sorted.skip(5).fold<int>(0, (a, e) => a + e.value),
          ),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GroupPanel('Покупки за период', Icons.shopping_bag_outlined, [
            Text(
              cost(purchases, 'price'),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text('Упаковок · ${purchases.length}   Без цены · $missing'),
            if (sum > 0) ...[
              const SizedBox(height: 18),
              for (final (i, e) in parts.indexed) ...[
                pair(e.key, money(e.value)),
                LinearProgressIndicator(
                  value: e.value / sum,
                  color: i == 0 ? colors.primary : hues[i - 1],
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(9),
                ),
                const SizedBox(height: 8),
              ],
            ] else if (missing > 0)
              const Text(
                'Добавьте цены в карточках продуктов для расчёта расходов.',
              ),
          ]),
          panel('Стоимость', [
            pair('Съедено за период', cost(eaten, 'cost')),
            pair('Выброшено за период', cost(losses, 'cost')),
            const Divider(),
            pair('В запасе сейчас', cost(stock, 'cost')),
            if (missing > 0 ||
                [...stock, ...eaten, ...losses].any((e) => e['cost'] == null))
              const Text('* Сумма по известным ценам.'),
          ]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel('Запасы сейчас', [
          Row(
            children: [
              SizedBox.square(
                dimension: 94,
                child: CustomPaint(
                  painter: _Ring(groups.values.toList(), hues),
                  child: Center(
                    child: Text(
                      '${stock.length}',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Позиций · ${names.length}'),
                    Text('Упаковок · ${stock.length}'),
                    Text(
                      'С ценой · ${stock.where((e) => e['cost'] != null).length}',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final (i, e) in groups.entries.indexed)
            Row(
              children: [
                CircleAvatar(radius: 5, backgroundColor: hues[i]),
                const SizedBox(width: 9),
                Expanded(child: pair(e.key, '${e.value}')),
              ],
            ),
          if (stock.isEmpty)
            const Text(
              'Добавьте продукты, чтобы увидеть распределение по срокам.',
            ),
        ]),

        if (stock.isNotEmpty)
          panel('Где хранятся продукты', [
            for (final e in counts.entries)
              if (e.value > 0)
                bar(e.key, e.value, stock.length, colors.primary),
          ]),
        panel('За выбранный период', [
          pair('Куплено упаковок', '${purchases.length}'),
          if (eaten.isEmpty && losses.isEmpty)
            const Text('Пока ничего не списано.')
          else ...[
            bar(
              'Съедено · операций',
              eaten.length,
              eaten.length + losses.length,
              hues[0],
            ),
            bar(
              'Выброшено · операций',
              losses.length,
              eaten.length + losses.length,
              hues[2],
            ),
          ],
          if (known.isNotEmpty)
            pair(
              'Съедено',
              '${known.fold<num>(0, (a, b) => a + b).round()} ккал${known.length == eaten.length ? '' : ' *'}',
            ),
        ]),
        if (known.isNotEmpty && known.length != eaten.length)
          const Text('* Только порции с указанной калорийностью.'),
      ],
    );
  }
}

class _Ring extends CustomPainter {
  final List<int> values;
  final List<Color> colors;
  _Ring(this.values, this.colors);
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final rect = (Offset.zero & s).deflate(7);
    final total = values.fold<int>(0, (n, v) => n + v);
    if (total == 0) {
      c.drawOval(rect, paint..color = colors.last.withAlpha(70));
      return;
    }
    double angle = -math.pi / 2;
    for (final (i, n) in values.indexed) {
      if (n == 0) continue;
      final sweep = math.pi * 2 * n / total;
      c.drawArc(
        rect,
        angle,
        sweep - (n == total ? 0 : math.min(sweep * .1, .045)),
        false,
        paint..color = colors[i],
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(_Ring old) => true;
}
