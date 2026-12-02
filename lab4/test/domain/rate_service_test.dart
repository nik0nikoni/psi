import 'package:currency_trends/domain/models.dart';
import 'package:currency_trends/domain/rate_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  // Wednesday 2 December 2026.
  final wednesday = DateTime.utc(2026, 12, 2);
  final friday = DateTime.utc(2026, 11, 27);
  final sunday = DateTime.utc(2026, 11, 29);

  late FakeRateSource source;
  late InMemoryRateStore store;
  late FixedClock clock;
  late RateService service;

  setUp(() {
    source = FakeRateSource();
    store = InMemoryRateStore();
    clock = FixedClock(DateTime(2026, 12, 2, 15, 30));
    service = RateService(source: source, store: store, clock: clock);
  });

  group('latest rates', () {
    test('today\'s rates are fetched and stored', () async {
      source.rates[wednesday] = ratesOn(wednesday);

      final result = await service.loadLatest();

      expect(result.rates!.date, wednesday);
      expect(result.isOtherDate, isFalse);
      expect(result.fromCache, isFalse);
      expect(store.days.keys, [wednesday]);
    });

    test('the newest day is asked online even when stored', () async {
      store.days[wednesday] = ratesOn(wednesday);
      source.rates[wednesday] = ratesOn(wednesday);

      final result = await service.loadLatest();

      expect(source.requested, [wednesday]);
      expect(result.fromCache, isFalse);
    });

    test(
      'offline with today stored: the stored rate of today is shown as cache',
      () async {
        store.days[wednesday] = ratesOn(wednesday);
        source.failAll = true;

        final result = await service.loadLatest();

        expect(result.fromCache, isTrue);
        expect(result.rates!.date, wednesday);
      },
    );

    test('older stored days are reused when stepping back', () async {
      final tuesday = DateTime.utc(2026, 12, 1);
      store.days[tuesday] = ratesOn(tuesday);

      final result = await service.loadLatest();

      expect(source.requested, [wednesday]);
      expect(result.rates!.date, tuesday);
    });

    test('on Sunday Friday is requested directly', () async {
      clock.value = DateTime(2026, 11, 29, 12);
      source.rates[friday] = ratesOn(friday);

      final result = await service.loadLatest();

      expect(source.requested, [friday]);
      expect(result.requestedDate, sunday);
      expect(result.rates!.date, friday);
      expect(result.isOtherDate, isTrue);
    });

    test(
      'not yet published today: steps back to the previous working day',
      () async {
        final tuesday = DateTime.utc(2026, 12, 1);
        source.rates[tuesday] = ratesOn(tuesday);

        final result = await service.loadLatest();

        expect(source.requested, [wednesday, tuesday]);
        expect(result.rates!.date, tuesday);
        expect(result.isOtherDate, isTrue);
      },
    );

    test('nothing in 10 working days: error, no rates', () async {
      final result = await service.loadLatest();

      expect(result.rates, isNull);
      expect(result.error, isNotNull);
      expect(source.requested, hasLength(RateService.maxStepsBack));
      expect(
        source.requested.any((d) => d.weekday >= DateTime.saturday),
        isFalse,
      );
    });

    test('no network: the newest stored day is offered as cache', () async {
      store.days[friday] = ratesOn(friday);
      store.days[DateTime.utc(2026, 11, 26)] = ratesOn(
        DateTime.utc(2026, 11, 26),
      );
      source.failAll = true;

      final result = await service.loadLatest();

      expect(result.fromCache, isTrue);
      expect(result.rates!.date, friday);
      expect(result.error, 'нет подключения к интернету');
    });

    test('no network and no cache: error only', () async {
      source.failAll = true;

      final result = await service.loadLatest();

      expect(result.rates, isNull);
      expect(result.fromCache, isFalse);
      expect(result.error, 'нет подключения к интернету');
    });

    test('store failure does not hide fresh rates', () async {
      source.rates[wednesday] = ratesOn(wednesday);
      store.failOnSave = true;

      final result = await service.loadLatest();

      expect(result.rates, isNotNull);
      expect(result.storeError, contains('диск заполнен'));
    });
  });

  group('history', () {
    test('week: only working days of the last 7 days are requested', () async {
      for (
        var day = DateTime.utc(2026, 11, 26);
        !day.isAfter(wednesday);
        day = day.add(const Duration(days: 1))
      ) {
        source.rates[day] = ratesOn(day);
      }

      final result = await service.loadHistory(7);

      expect(result.from, DateTime.utc(2026, 11, 26));
      expect(result.to, wednesday);
      expect(source.requested.toSet(), {
        DateTime.utc(2026, 11, 26),
        DateTime.utc(2026, 11, 27),
        DateTime.utc(2026, 11, 30),
        DateTime.utc(2026, 12, 1),
        wednesday,
      });
      expect(result.days.map((d) => d.date), [
        DateTime.utc(2026, 11, 26),
        DateTime.utc(2026, 11, 27),
        DateTime.utc(2026, 11, 30),
        DateTime.utc(2026, 12, 1),
        wednesday,
      ]);
      expect(result.fromCache, isFalse);
      expect(result.dataAsOf, wednesday);
    });

    test('month: 22 working days, received days are stored', () async {
      final result = await service.loadHistory(30);

      expect(result.from, DateTime.utc(2026, 11, 3));
      expect(source.requested, hasLength(22));
      expect(result.days, isEmpty);
      expect(result.dataAsOf, isNull);
    });

    test('stored days are not requested again', () async {
      store.days[DateTime.utc(2026, 11, 30)] = ratesOn(
        DateTime.utc(2026, 11, 30),
      );
      store.days[DateTime.utc(2026, 12, 1)] = ratesOn(
        DateTime.utc(2026, 12, 1),
      );

      await service.loadHistory(7);

      expect(source.requested, isNot(contains(DateTime.utc(2026, 11, 30))));
      expect(source.requested, isNot(contains(DateTime.utc(2026, 12, 1))));
    });

    test('the newest working day is asked again even when the whole period is stored', () async {
      for (final day in [
        DateTime.utc(2026, 11, 26),
        DateTime.utc(2026, 11, 27),
        DateTime.utc(2026, 11, 30),
        DateTime.utc(2026, 12, 1),
        wednesday,
      ]) {
        store.days[day] = ratesOn(day);
      }
      source.failAll = true;

      final result = await service.loadHistory(7);

      expect(source.requested.toSet(), {wednesday});
      expect(result.fromCache, isTrue);
      expect(result.days, hasLength(5));
      expect(result.dataAsOf, wednesday);
    });

    test(
      'days without rates (holiday, not yet published) are skipped',
      () async {
        source.rates[DateTime.utc(2026, 11, 30)] = ratesOn(
          DateTime.utc(2026, 11, 30),
        );

        final result = await service.loadHistory(7);

        expect(result.days.map((d) => d.date), [DateTime.utc(2026, 11, 30)]);
        expect(store.days.keys, [DateTime.utc(2026, 11, 30)]);
      },
    );

    test(
      'no network: stored days of the period are returned as cache',
      () async {
        store.days[DateTime.utc(2026, 11, 30)] = ratesOn(
          DateTime.utc(2026, 11, 30),
          eurRate: 20.1,
        );
        store.days[DateTime.utc(2026, 10, 1)] = ratesOn(
          DateTime.utc(2026, 10, 1),
        );
        source.failAll = true;

        final result = await service.loadHistory(7);

        expect(result.fromCache, isTrue);
        expect(result.error, 'нет подключения к интернету');
        expect(result.days.map((d) => d.date), [DateTime.utc(2026, 11, 30)]);
        expect(result.dataAsOf, DateTime.utc(2026, 11, 30));
      },
    );

    test('failure in the middle keeps the days received before it', () async {
      final smallBatches = RateService(
        source: source,
        store: store,
        clock: clock,
        parallelRequests: 1,
      );
      source.rates[DateTime.utc(2026, 11, 26)] = ratesOn(
        DateTime.utc(2026, 11, 26),
      );
      source.failOn.add(DateTime.utc(2026, 11, 27));

      final result = await smallBatches.loadHistory(7);

      expect(result.fromCache, isTrue);
      expect(result.days.map((d) => d.date), [DateTime.utc(2026, 11, 26)]);
      expect(store.days.keys, [DateTime.utc(2026, 11, 26)]);
    });

    test(
      'a request that fails once is retried and the period stays complete',
      () async {
        for (final day in [
          DateTime.utc(2026, 11, 30),
          DateTime.utc(2026, 12, 1),
          wednesday,
        ]) {
          source.rates[day] = ratesOn(day);
        }
        source.failOnceOn.add(DateTime.utc(2026, 12, 1));

        final result = await service.loadHistory(7);

        expect(result.fromCache, isFalse);
        expect(result.error, isNull);
        expect(result.days, hasLength(3));
      },
    );

    test('one day failing twice does not stop the other days', () async {
      for (final day in [DateTime.utc(2026, 11, 30), wednesday]) {
        source.rates[day] = ratesOn(day);
      }
      source.failOn.add(DateTime.utc(2026, 12, 1));

      final result = await service.loadHistory(7);

      expect(result.days.map((d) => d.date), [
        DateTime.utc(2026, 11, 30),
        wednesday,
      ]);
      expect(result.fromCache, isTrue);
      expect(result.error, 'нет подключения к интернету');
    });

    test(
      'offline: stops after the first batch instead of waiting for every day',
      () async {
        source.failAll = true;

        await service.loadHistory(30);

        // First batch of 4 days, each asked twice.
        expect(source.requested, hasLength(8));
      },
    );

    test('series gives the pair rate for every day, oldest first', () async {
      source.rates[DateTime.utc(2026, 11, 30)] = ratesOn(
        DateTime.utc(2026, 11, 30),
        eurRate: 20.0,
      );
      source.rates[wednesday] = ratesOn(wednesday, eurRate: 21.0);

      final result = await service.loadHistory(7);

      expect(result.series('EUR', 'MDL'), [
        RatePoint(DateTime.utc(2026, 11, 30), 20.0),
        RatePoint(wednesday, 21.0),
      ]);
      expect(result.series('MDL', 'EUR').last.value, closeTo(1 / 21.0, 1e-12));
      expect(result.series('EUR', 'XXX'), isEmpty);
    });
  });
}
