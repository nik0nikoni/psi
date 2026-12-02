import 'models.dart';

/// Source of official rates (bnm.md).
abstract interface class RateSource {
  /// Rates for [date], or `null` when the source has no rates for that day.
  /// Throws [RateSourceException] when the source cannot be used.
  Future<DailyRates?> fetch(DateTime date);
}

/// Local storage of received days; survives application restarts.
abstract interface class RateStore {
  /// All stored days by date; an unreadable store is returned as empty.
  Future<Map<DateTime, DailyRates>> loadAll();

  /// Adds or replaces the given days. Throws [RateStoreException] when it cannot write.
  Future<void> saveAll(Iterable<DailyRates> days);
}

abstract interface class Clock {
  DateTime now();
}

sealed class RateSourceException implements Exception {
  const RateSourceException(this.message);

  /// User-readable reason in Russian.
  final String message;

  @override
  String toString() => message;
}

final class RateSourceUnavailableException extends RateSourceException {
  const RateSourceUnavailableException(super.message);
}

final class MalformedRatesException extends RateSourceException {
  const MalformedRatesException(super.message);
}

final class RateStoreException implements Exception {
  const RateStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}
