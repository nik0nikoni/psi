import 'package:currency_trends/domain/rate_service.dart';
import 'package:currency_trends/ui/app.dart';
import 'package:currency_trends/ui/comparison_controller.dart';
import 'package:currency_trends/ui/converter_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  testWidgets('month history is cached at start-up, so the week works offline later', (tester) async {
    final source = FakeRateSource();
    final store = InMemoryRateStore();
    for (var day = DateTime.utc(2026, 11, 3); !day.isAfter(DateTime.utc(2026, 12, 2)); day = day.add(const Duration(days: 1))) {
      source.rates[day] = ratesOn(day);
    }
    final service = RateService(source: source, store: store, clock: FixedClock(DateTime(2026, 12, 2, 15)));
    final week = ComparisonController(rateService: service, dayCount: 7);

    await tester.pumpWidget(CurrencyApp(
      converter: ConverterController(rateService: service),
      week: week,
      month: ComparisonController(rateService: service, dayCount: 30),
    ));
    await tester.pumpAndSettle();

    // 22 working days of the month, without opening the month tab.
    expect(store.days, hasLength(22));

    source.failAll = true;
    await tester.tap(find.text('Неделя'));
    await tester.pumpAndSettle();

    expect(week.series, hasLength(5));
    expect(find.textContaining('Показаны сохранённые данные, актуальны на 02.12.2026'), findsOneWidget);
  });
}
