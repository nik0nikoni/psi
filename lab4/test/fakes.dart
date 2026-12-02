import 'dart:io';

import 'package:currency_trends/domain/abstractions.dart';
import 'package:currency_trends/domain/models.dart';

const eur = Currency(code: 'EUR', name: 'Euro', nominal: 1, rateInMdl: 20.15);
const usd = Currency(code: 'USD', name: 'US Dollar', nominal: 1, rateInMdl: 18.4524);
const huf = Currency(code: 'HUF', name: 'Hungarian Forint', nominal: 100, rateInMdl: 5.465);

final retrievedAt = DateTime.utc(2026, 12, 2, 8);

DailyRates ratesOn(DateTime date, {double eurRate = 20.15}) => DailyRates(
      date: date,
      currencies: [
        Currency(code: 'EUR', name: 'Euro', nominal: 1, rateInMdl: eurRate),
        usd,
        huf,
      ],
      retrievedAt: retrievedAt,
    );

String readFixture() => File('test/fixtures/bnm_2026-12-02.xml').readAsStringSync();

class FixedClock implements Clock {
  FixedClock(this.value);

  DateTime value;

  @override
  DateTime now() => value;
}

/// Answers from a map; missing dates mean "no rates"; [failOn] dates throw like a network failure.
class FakeRateSource implements RateSource {
  FakeRateSource([Map<DateTime, DailyRates>? rates]) : rates = rates ?? {};

  final Map<DateTime, DailyRates> rates;
  final Set<DateTime> failOn = {};

  /// Dates that fail on the first request only, like a short network hiccup.
  final Set<DateTime> failOnceOn = {};
  bool failAll = false;
  final List<DateTime> requested = [];

  @override
  Future<DailyRates?> fetch(DateTime date) async {
    requested.add(date);
    if (failAll || failOn.contains(date) || failOnceOn.remove(date)) {
      throw const RateSourceUnavailableException('нет подключения к интернету');
    }
    return rates[date];
  }
}

class InMemoryRateStore implements RateStore {
  InMemoryRateStore([Map<DateTime, DailyRates>? days]) : days = days ?? {};

  final Map<DateTime, DailyRates> days;
  bool failOnSave = false;
  int saveCalls = 0;

  @override
  Future<Map<DateTime, DailyRates>> loadAll() async => {...days};

  @override
  Future<void> saveAll(Iterable<DailyRates> newDays) async {
    saveCalls++;
    if (failOnSave) {
      throw const RateStoreException('не удалось сохранить кэш курсов: диск заполнен');
    }
    for (final day in newDays) {
      days[day.date] = day;
    }
  }
}
