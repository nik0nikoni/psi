import 'package:currency_trends/domain/rate_service.dart';
import 'package:currency_trends/ui/comparison_controller.dart';
import 'package:currency_trends/ui/comparison_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  late FakeRateSource source;
  late InMemoryRateStore store;

  setUp(() {
    source = FakeRateSource();
    store = InMemoryRateStore();
  });

  ComparisonController controllerFor(int days) => ComparisonController(
        rateService: RateService(source: source, store: store, clock: FixedClock(DateTime(2026, 12, 2, 15))),
        dayCount: days,
      );

  Future<ComparisonController> pump(WidgetTester tester, int days, String title) async {
    final controller = controllerFor(days);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ComparisonScreen(controller: controller, title: title))));
    await controller.load();
    await tester.pumpAndSettle();
    return controller;
  }

  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!.replaceAll(' ', ' ').replaceAll(' ', ' ');

  /// EUR rates for the working days 26.11 … 02.12: 20.00, 19.50, 21.00, 20.50, 22.00.
  void seedWeek() {
    final values = {
      DateTime.utc(2026, 11, 26): 20.0,
      DateTime.utc(2026, 11, 27): 19.5,
      DateTime.utc(2026, 11, 30): 21.0,
      DateTime.utc(2026, 12, 1): 20.5,
      DateTime.utc(2026, 12, 2): 22.0,
    };
    values.forEach((date, rate) => source.rates[date] = ratesOn(date, eurRate: rate));
  }

  testWidgets('week screen shows chart, min, max, average, change and trend', (tester) async {
    seedWeek();
    await pump(tester, 7, 'Сравнение за неделю');

    expect(find.text('Сравнение за неделю'), findsOneWidget);
    expect(textOf(tester, 'periodText'), 'Период: 26.11.2026 — 02.12.2026');
    expect(find.byKey(const Key('rateChart')), findsOneWidget);
    expect(textOf(tester, 'minValue'), '19,5000 MDL');
    expect(textOf(tester, 'maxValue'), '22,0000 MDL');
    expect(textOf(tester, 'averageValue'), '20,6000 MDL');
    expect(textOf(tester, 'changeValue'), '+2,0000 MDL');
    expect(textOf(tester, 'changePercentValue'), '+10,00 %');
    expect(textOf(tester, 'trendText'), 'Тенденция: Рост');
  });

  testWidgets('swapping the pair turns growth into a fall', (tester) async {
    seedWeek();
    final controller = await pump(tester, 7, 'Сравнение за неделю');

    controller.swap();
    await tester.pumpAndSettle();

    expect(textOf(tester, 'trendText'), 'Тенденция: Падение');
    expect(textOf(tester, 'changePercentValue'), '-9,09 %');
  });

  testWidgets('month screen covers 30 days', (tester) async {
    for (final date in [DateTime.utc(2026, 11, 3), DateTime.utc(2026, 11, 17), DateTime.utc(2026, 12, 2)]) {
      source.rates[date] = ratesOn(date);
    }
    await pump(tester, 30, 'Сравнение за месяц');

    expect(textOf(tester, 'periodText'), 'Период: 03.11.2026 — 02.12.2026');
    expect(textOf(tester, 'trendText'), 'Тенденция: Без изменений');
    expect(textOf(tester, 'changePercentValue'), '+0,00 %');
  });

  testWidgets('no data: message and retry instead of the chart', (tester) async {
    await pump(tester, 7, 'Сравнение за неделю');

    expect(find.byKey(const Key('rateChart')), findsNothing);
    expect(find.text('Нет опубликованных курсов за этот период.'), findsOneWidget);
    expect(find.byKey(const Key('retryButton')), findsOneWidget);
  });

  testWidgets('offline with stored days: chart from cache with the data date', (tester) async {
    store.days[DateTime.utc(2026, 11, 27)] = ratesOn(DateTime.utc(2026, 11, 27), eurRate: 20.0);
    store.days[DateTime.utc(2026, 11, 30)] = ratesOn(DateTime.utc(2026, 11, 30), eurRate: 20.2);
    source.failAll = true;
    await pump(tester, 7, 'Сравнение за неделю');

    expect(
      find.text('Нет связи с источником (нет подключения к интернету). Показаны сохранённые данные, актуальны на 30.11.2026.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('rateChart')), findsOneWidget);
    expect(textOf(tester, 'trendText'), 'Тенденция: Рост');
  });

  testWidgets('offline without stored days: clear message, no crash', (tester) async {
    source.failAll = true;
    await pump(tester, 30, 'Сравнение за месяц');

    expect(find.textContaining('нет сохранённых данных за этот период'), findsOneWidget);
    expect(find.byKey(const Key('rateChart')), findsNothing);
  });
}
