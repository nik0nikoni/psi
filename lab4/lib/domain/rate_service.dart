import 'abstractions.dart';
import 'conversion.dart';
import 'models.dart';

/// Rates for the converter screen.
class LatestRatesResult {
  const LatestRatesResult({required this.requestedDate, this.rates, this.fromCache = false, this.error, this.storeError});

  final DateTime requestedDate;

  /// Rates to use; `null` when nothing is available.
  final DailyRates? rates;

  /// True when the source failed and the last stored day is shown instead.
  final bool fromCache;

  /// Why fresh rates could not be loaded (source failure or no rates found).
  final String? error;

  /// Rates were loaded but could not be stored.
  final String? storeError;

  bool get isOtherDate => rates != null && rates!.date != requestedDate;
}

/// Daily rates for a comparison period.
class HistoryResult {
  const HistoryResult({required this.from, required this.to, required this.days, this.fromCache = false, this.error});

  final DateTime from;
  final DateTime to;

  /// Days with rates inside the period, oldest first.
  final List<DailyRates> days;

  /// True when the source failed and only stored days are shown.
  final bool fromCache;
  final String? error;

  /// Latest day with data — the date the shown data is current for.
  DateTime? get dataAsOf => days.isEmpty ? null : days.last.date;

  /// Rate of the pair for every day where both currencies are quoted.
  List<RatePoint> series(String fromCode, String toCode) => [
        for (final day in days)
          if (day.find(fromCode) case final from?)
            if (day.find(toCode) case final to?) RatePoint(day.date, CurrencyConverter.pairRate(from, to)),
      ];
}

/// Decides which days to request, reuses stored days and falls back to them when the source fails.
class RateService {
  RateService({required this._source, required this._store, required this._clock, this.parallelRequests = 4});

  /// How far back the converter looks for the last published rates.
  static const maxStepsBack = 10;

  final RateSource _source;
  final RateStore _store;
  final Clock _clock;
  final int parallelRequests;

  DateTime get today => dateOnly(_clock.now());

  Future<LatestRatesResult> loadLatest() async {
    final requested = today;
    final stored = await _store.loadAll();
    var date = _workingDayOnOrBefore(requested);

    try {
      for (var step = 0; step < maxStepsBack; step++) {
        // The newest working day is always asked online: it also tells whether the source is reachable,
        // so that stored data is never shown as fresh while the device is offline.
        final rates = step == 0 ? await _source.fetch(date) : stored[date] ?? await _source.fetch(date);
        if (rates != null) {
          final storeError = step > 0 && stored.containsKey(date) ? null : await _trySave([rates]);
          return LatestRatesResult(requestedDate: requested, rates: rates, storeError: storeError);
        }
        date = _workingDayOnOrBefore(date.subtract(const Duration(days: 1)));
      }
    } on RateSourceException catch (exception) {
      return LatestRatesResult(
        requestedDate: requested,
        rates: _latestOf(stored.values),
        fromCache: stored.isNotEmpty,
        error: exception.message,
      );
    }

    return LatestRatesResult(
      requestedDate: requested,
      error: 'курсы за последние $maxStepsBack рабочих дней не найдены',
    );
  }

  /// Rates for the last [dayCount] calendar days including today.
  Future<HistoryResult> loadHistory(int dayCount) async {
    final to = today;
    final from = to.subtract(Duration(days: dayCount - 1));
    final stored = await _store.loadAll();
    final workingDays = _workingDays(from, to).toList();
    // Past days never change and are reused; the newest one is always asked to detect being offline.
    final missing = [
      for (final day in workingDays)
        if (!stored.containsKey(day) || day == workingDays.last) day,
    ];

    final received = <DailyRates>[];
    String? error;
    for (var start = 0; start < missing.length; start += parallelRequests) {
      final batch = missing.skip(start).take(parallelRequests).toList();
      final outcomes = await Future.wait(batch.map(_fetchWithRetry));
      received.addAll(outcomes.map((outcome) => outcome.rates).whereType<DailyRates>());
      final failures = outcomes.where((outcome) => outcome.error != null).toList();
      error ??= failures.firstOrNull?.error;
      // A batch where every request failed means the source is down; waiting for the rest would only add timeouts.
      if (failures.length == batch.length) {
        break;
      }
    }

    if (received.isNotEmpty) {
      await _trySave(received);
    }

    final byDate = {...stored, for (final day in received) day.date: day};
    final days = byDate.values.where((day) => !day.date.isBefore(from) && !day.date.isAfter(to)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return HistoryResult(from: from, to: to, days: days, fromCache: error != null, error: error);
  }

  /// One failed day must not cost the whole period: an unavailable source is asked once more.
  Future<({DailyRates? rates, String? error})> _fetchWithRetry(DateTime date) async {
    for (var attempt = 1;; attempt++) {
      try {
        return (rates: await _source.fetch(date), error: null);
      } on RateSourceUnavailableException catch (exception) {
        if (attempt >= 2) {
          return (rates: null, error: exception.message);
        }
      } on MalformedRatesException catch (exception) {
        return (rates: null, error: exception.message);
      }
    }
  }

  Future<String?> _trySave(List<DailyRates> days) async {
    try {
      await _store.saveAll(days);
      return null;
    } on RateStoreException catch (exception) {
      return exception.message;
    }
  }

  static DailyRates? _latestOf(Iterable<DailyRates> days) {
    DailyRates? latest;
    for (final day in days) {
      if (latest == null || day.date.isAfter(latest.date)) {
        latest = day;
      }
    }
    return latest;
  }

  /// bnm.md answers for weekends with Friday's rates labelled with the weekend date, so weekends are skipped.
  static DateTime _workingDayOnOrBefore(DateTime date) => switch (date.weekday) {
        DateTime.saturday => date.subtract(const Duration(days: 1)),
        DateTime.sunday => date.subtract(const Duration(days: 2)),
        _ => date,
      };

  static Iterable<DateTime> _workingDays(DateTime from, DateTime to) sync* {
    for (var day = from; !day.isAfter(to); day = day.add(const Duration(days: 1))) {
      if (day.weekday != DateTime.saturday && day.weekday != DateTime.sunday) {
        yield day;
      }
    }
  }
}
