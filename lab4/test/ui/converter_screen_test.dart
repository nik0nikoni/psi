import 'package:currency_trends/domain/rate_service.dart';
import 'package:currency_trends/ui/converter_controller.dart';
import 'package:currency_trends/ui/converter_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  final wednesday = DateTime.utc(2026, 12, 2);
  late FakeRateSource source;
  late InMemoryRateStore store;
  late ConverterController controller;

  setUp(() {
    source = FakeRateSource();
    store = InMemoryRateStore();
    controller = ConverterController(
      rateService: RateService(source: source, store: store, clock: FixedClock(DateTime(2026, 12, 2, 15))),
    );
  });

  Future<void> pumpLoaded(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ConverterScreen(controller: controller))));
    await controller.load();
    await tester.pumpAndSettle();
  }

  // ru number format separates thousands with a no-break space.
  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!.replaceAll(' ', ' ').replaceAll(' ', ' ');

  testWidgets('converts EUR to MDL and shows rate date and source', (tester) async {
    source.rates[wednesday] = ratesOn(wednesday);
    await pumpLoaded(tester);

    await tester.enterText(find.byKey(const Key('amountField')), '100');
    await tester.pump();
    await tester.tap(find.byKey(const Key('convertButton')));
    await tester.pump();

    expect(textOf(tester, 'resultText'), '100 EUR = 2 015,00 MDL');
    expect(textOf(tester, 'unitRatesText'), '1 EUR = 20,1500 MDL · 1 MDL = 0,0496 EUR');
    expect(textOf(tester, 'rateInfo'), 'Курс на 02.12.2026 · Источник: Национальный банк Молдовы (bnm.md)');
  });

  testWidgets('swap converts in the reverse direction', (tester) async {
    source.rates[wednesday] = ratesOn(wednesday);
    await pumpLoaded(tester);

    await tester.enterText(find.byKey(const Key('amountField')), '2015');
    await tester.tap(find.byKey(const Key('swapButton')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('convertButton')));
    await tester.pump();

    expect(textOf(tester, 'resultText'), '2 015 MDL = 100,00 EUR');
  });

  testWidgets('convert button is disabled until an amount is entered', (tester) async {
    source.rates[wednesday] = ratesOn(wednesday);
    await pumpLoaded(tester);

    FilledButton button() => tester.widget<FilledButton>(find.byKey(const Key('convertButton')));
    expect(button().onPressed, isNull);

    await tester.enterText(find.byKey(const Key('amountField')), '5');
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  testWidgets('invalid amount shows an error and no result', (tester) async {
    source.rates[wednesday] = ratesOn(wednesday);
    await pumpLoaded(tester);

    await tester.enterText(find.byKey(const Key('amountField')), '-5');
    await tester.pump();
    await tester.tap(find.byKey(const Key('convertButton')));
    await tester.pump();

    expect(find.text('Сумма должна быть больше нуля.'), findsOneWidget);
    expect(textOf(tester, 'resultText'), isEmpty);

    await tester.enterText(find.byKey(const Key('amountField')), 'abc');
    await tester.tap(find.byKey(const Key('convertButton')));
    await tester.pump();
    expect(find.text('Сумма должна быть числом, например 100 или 12,5.'), findsOneWidget);
  });

  testWidgets('same currency gives the same amount', (tester) async {
    source.rates[wednesday] = ratesOn(wednesday);
    await pumpLoaded(tester);

    controller.setTo('EUR');
    await tester.enterText(find.byKey(const Key('amountField')), '100');
    await tester.pump();
    await tester.tap(find.byKey(const Key('convertButton')));
    await tester.pump();

    expect(textOf(tester, 'resultText'), '100 EUR = 100,00 EUR');
  });

  testWidgets('offline with cache: shows the stored rate and its date', (tester) async {
    final friday = DateTime.utc(2026, 11, 27);
    store.days[friday] = ratesOn(friday);
    source.failAll = true;
    await pumpLoaded(tester);

    expect(
      find.text('Нет связи с источником (нет подключения к интернету). '
          'Показан сохранённый курс, данные актуальны на 27.11.2026.'),
      findsOneWidget,
    );
    expect(textOf(tester, 'rateInfo'), startsWith('Курс на 27.11.2026'));
  });

  testWidgets('offline without cache: error and retry button, no crash', (tester) async {
    source.failAll = true;
    await pumpLoaded(tester);

    expect(find.textContaining('Не удалось получить курсы: нет подключения к интернету'), findsOneWidget);
    expect(find.byKey(const Key('retryButton')), findsOneWidget);

    source.failAll = false;
    source.rates[wednesday] = ratesOn(wednesday);
    await tester.tap(find.byKey(const Key('retryButton')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('retryButton')), findsNothing);
    expect(textOf(tester, 'rateInfo'), startsWith('Курс на 02.12.2026'));
  });

  testWidgets('rates not yet published today: notice names the date shown', (tester) async {
    final tuesday = DateTime.utc(2026, 12, 1);
    source.rates[tuesday] = ratesOn(tuesday);
    await pumpLoaded(tester);

    expect(find.text('На 02.12.2026 курс ещё не опубликован, показан курс на 01.12.2026.'), findsOneWidget);
  });
}
