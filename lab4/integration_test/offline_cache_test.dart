import 'dart:io';

import 'package:currency_trends/data/file_rate_store.dart';
import 'package:currency_trends/data/system_clock.dart';
import 'package:currency_trends/domain/abstractions.dart';
import 'package:currency_trends/domain/models.dart';
import 'package:currency_trends/domain/rate_service.dart';
import 'package:currency_trends/ui/app.dart';
import 'package:currency_trends/ui/comparison_controller.dart';
import 'package:currency_trends/ui/converter_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

/// Stand-in for bnm.md: answers every working day while [online], fails like airplane mode otherwise.
class SwitchableSource implements RateSource {
  bool online = true;

  @override
  Future<DailyRates?> fetch(DateTime date) async {
    if (!online) {
      throw const RateSourceUnavailableException('нет подключения к интернету');
    }
    final eur = 20 + date.day / 100;
    return DailyRates(
      date: date,
      currencies: [
        Currency(code: 'EUR', name: 'Euro', nominal: 1, rateInMdl: eur),
        const Currency(code: 'USD', name: 'US Dollar', nominal: 1, rateInMdl: 18.45),
      ],
      retrievedAt: DateTime.now(),
    );
  }
}

String two(int value) => value.toString().padLeft(2, '0');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late File cacheFile;
  final source = SwitchableSource();

  setUpAll(() async {
    cacheFile = File('${(await getApplicationSupportDirectory()).path}/integration-test-cache.json');
    if (cacheFile.existsSync()) {
      cacheFile.deleteSync();
    }
  });

  /// Builds the app the way main.dart does, with a fresh store instance — like a new process after a restart.
  Future<void> startApp(WidgetTester tester) async {
    const clock = SystemClock();
    final service = RateService(source: source, store: FileRateStore(cacheFile), clock: clock);
    await tester.pumpWidget(CurrencyApp(
      key: UniqueKey(),
      converter: ConverterController(rateService: service),
      week: ComparisonController(rateService: service, dayCount: 7),
      month: ComparisonController(rateService: service, dayCount: 30),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('online run fills the cache, offline restart shows cached data with its date', (tester) async {
    source.online = true;
    await startApp(tester);

    await tester.tap(find.text('Месяц'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rateChart')), findsOneWidget);
    expect(find.textContaining('Нет связи'), findsNothing);
    expect(cacheFile.existsSync(), isTrue);

    // Restart without network (airplane mode).
    source.online = false;
    await startApp(tester);

    final newest = _newestWorkingDay(DateTime.now());
    final asOf = '${two(newest.day)}.${two(newest.month)}.${newest.year}';
    expect(find.textContaining('Показан сохранённый курс, данные актуальны на $asOf'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amountField')), '100');
    await tester.pump();
    await tester.tap(find.byKey(const Key('convertButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('100 EUR = '), findsOneWidget);

    await tester.tap(find.text('Месяц'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Показаны сохранённые данные, актуальны на $asOf'), findsOneWidget);
    expect(find.byKey(const Key('rateChart')), findsOneWidget);
    expect(find.byKey(const Key('trendText')), findsOneWidget);
  });

  testWidgets('offline without cache: message and retry, no crash', (tester) async {
    cacheFile.deleteSync();
    source.online = false;
    await startApp(tester);

    expect(find.textContaining('Не удалось получить курсы'), findsOneWidget);
    expect(find.byKey(const Key('retryButton')), findsOneWidget);

    source.online = true;
    await tester.tap(find.byKey(const Key('retryButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('retryButton')), findsNothing);
  });
}

DateTime _newestWorkingDay(DateTime now) {
  var day = DateTime(now.year, now.month, now.day);
  while (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
    day = day.subtract(const Duration(days: 1));
  }
  return day;
}
