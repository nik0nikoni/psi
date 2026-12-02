import 'dart:convert';
import 'dart:io';

import '../domain/abstractions.dart';
import '../domain/models.dart';

/// Keeps received days in one JSON file: `{"days": [{"date", "retrievedAt", "currencies": [...]}]}`.
class FileRateStore implements RateStore {
  FileRateStore(this._file, {this.keepDays = 120});

  final File _file;

  /// Days older than this (relative to the newest stored day) are dropped to keep the file small.
  final int keepDays;

  @override
  Future<Map<DateTime, DailyRates>> loadAll() async {
    try {
      if (!await _file.exists()) {
        return {};
      }
      final json = jsonDecode(await _file.readAsString());
      final days = <DateTime, DailyRates>{};
      for (final item in (json as Map<String, dynamic>)['days'] as List<dynamic>) {
        final day = _dayFromJson(item as Map<String, dynamic>);
        if (day != null) {
          days[day.date] = day;
        }
      }
      return days;
    } on Object catch (_) {
      // A missing, unreadable or damaged cache is treated as an empty one.
      return {};
    }
  }

  @override
  Future<void> saveAll(Iterable<DailyRates> days) async {
    final merged = {...await loadAll(), for (final day in days) day.date: day};
    final newest = merged.keys.fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    final kept = merged.values
        .where((day) => newest == null || newest.difference(day.date).inDays < keepDays)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    final temporary = File('${_file.path}.tmp');
    try {
      await _file.parent.create(recursive: true);
      await temporary.writeAsString(jsonEncode({'days': kept.map(_dayToJson).toList()}), flush: true);
      // The new content replaces the old file only when it is fully written.
      await temporary.rename(_file.path);
    } on FileSystemException catch (exception) {
      throw RateStoreException('не удалось сохранить кэш курсов: ${exception.message}');
    }
  }

  static Map<String, dynamic> _dayToJson(DailyRates day) => {
        'date': day.date.toIso8601String().substring(0, 10),
        'retrievedAt': day.retrievedAt.toUtc().toIso8601String(),
        'currencies': [
          for (final currency in day.currencies)
            if (currency.code != Currency.mdl.code)
              {
                'code': currency.code,
                'name': currency.name,
                'nominal': currency.nominal,
                'rateInMdl': currency.rateInMdl,
              },
        ],
      };

  static DailyRates? _dayFromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse(json['date'] as String? ?? '');
    final retrievedAt = DateTime.tryParse(json['retrievedAt'] as String? ?? '');
    final currencies = [
      for (final item in json['currencies'] as List<dynamic>? ?? const [])
        ?_currencyFromJson(item),
    ];
    if (date == null || retrievedAt == null || currencies.isEmpty) {
      return null;
    }
    return DailyRates(date: date, currencies: currencies, retrievedAt: retrievedAt);
  }

  static Currency? _currencyFromJson(Object? item) {
    if (item is! Map<String, dynamic>) {
      return null;
    }
    final code = item['code'];
    final nominal = item['nominal'];
    final rate = item['rateInMdl'];
    if (code is! String || code.length != 3 || nominal is! int || nominal <= 0 || rate is! num || rate <= 0) {
      return null;
    }
    return Currency(code: code, name: item['name'] as String? ?? code, nominal: nominal, rateInMdl: rate.toDouble());
  }
}
