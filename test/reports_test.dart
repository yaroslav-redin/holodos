import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fridge_graveyard/dashboard.dart';

void main() {
  test('Границы местного дня, прошлый год, високосный месяц', () {
    final now = DateTime(2025, 1, 3);
    final previous = periodRange(Span.previous, now, null);
    expect(inPeriod('2024-12-31T23:59:59', previous), isTrue);
    expect(inPeriod('2025-01-01', previous), isFalse);
    expect(periodRange(Span.previous, DateTime(2024, 3), null)!.end.day, 29);
    expect(periodRange(Span.week, now, null)!.start, DateTime(2024, 12, 28));
    expect(inPeriod('2001-01-01', periodRange(Span.all, now, null)), isTrue);
    final custom = DateTimeRange(start: now, end: now);
    expect(
      inPeriod('2025-01-03T22:00', periodRange(Span.custom, now, custom)),
      isTrue,
    );
    expect(inPeriod('2025-01-04', custom), isFalse);
  });
  testWidgets('Расходы по упаковкам без повторного учёта списаний', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Dashboard(
              tab: ReportTab.spending,
              now: DateTime(2026),
              stock: const [],
              purchases: const [
                {'name': 'Сок', 'price': 1234},
                {'name': 'Сок', 'price': 1000},
                {'name': 'Яблоко', 'price': null},
              ],
              eaten: const [
                {'cost': 500},
              ],
              losses: const [
                {'cost': 700},
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('22,34 ₽ *'), findsOneWidget);
    expect(find.text('22,34 ₽'), findsOneWidget);
    expect(find.text('Сок'), findsOneWidget);
    expect(find.text('7 ₽'), findsOneWidget);
  });
  testWidgets('Выбор периода и раздела при ширине 320', (t) async {
    ReportTab tab = ReportTab.stock;
    Span span = Span.month;
    final now = DateTime(2026, 12, 17);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 292,
            child: ReportControls(
              tab: tab,
              span: span,
              now: now,
              range: periodRange(span, now, null),
              onTab: (v) => tab = v,
              onSpan: (v, r) => span = v,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Расходы'));
    await t.pumpAndSettle();
    expect(tab, ReportTab.spending);
    await t.tap(find.text('Этот месяц'));
    await t.pumpAndSettle();
    await t.tap(find.text('Прошлый месяц'));
    await t.pumpAndSettle();
    expect(span, Span.previous);
  });
}
