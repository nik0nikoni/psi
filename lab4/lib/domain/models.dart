/// A currency quoted by the National Bank of Moldova: [rateInMdl] lei for [nominal] units.
class Currency {
  const Currency({
    required this.code,
    required this.name,
    required this.nominal,
    required this.rateInMdl,
  });

  static const mdl = Currency(code: 'MDL', name: 'Moldovan Leu', nominal: 1, rateInMdl: 1);

  final String code;
  final String name;
  final int nominal;
  final double rateInMdl;

  /// Price of one unit in MDL.
  double get unitRate => rateInMdl / nominal;

  @override
  bool operator ==(Object other) =>
      other is Currency &&
      other.code == code &&
      other.name == name &&
      other.nominal == nominal &&
      other.rateInMdl == rateInMdl;

  @override
  int get hashCode => Object.hash(code, name, nominal, rateInMdl);

  @override
  String toString() => 'Currency($code, $nominal, $rateInMdl)';
}

/// Official rates published for one day.
class DailyRates {
  DailyRates({
    required DateTime date,
    required List<Currency> currencies,
    required this.retrievedAt,
  })  : date = dateOnly(date),
        currencies = _withMdlSorted(currencies);

  /// Day the rates belong to (UTC midnight, used as a date-only key).
  final DateTime date;

  /// Currencies sorted by code, MDL included.
  final List<Currency> currencies;

  /// Moment the rates were received from the source.
  final DateTime retrievedAt;

  Currency? find(String code) {
    for (final currency in currencies) {
      if (currency.code == code) {
        return currency;
      }
    }
    return null;
  }

  static List<Currency> _withMdlSorted(List<Currency> currencies) {
    final list = [...currencies];
    if (!list.any((currency) => currency.code == Currency.mdl.code)) {
      list.add(Currency.mdl);
    }
    list.sort((a, b) => a.code.compareTo(b.code));
    return List.unmodifiable(list);
  }
}

/// Value of the indicator (rate of a currency pair) on a day.
class RatePoint {
  RatePoint(DateTime date, this.value) : date = dateOnly(date);

  final DateTime date;
  final double value;

  @override
  bool operator ==(Object other) => other is RatePoint && other.date == date && other.value == value;

  @override
  int get hashCode => Object.hash(date, value);

  @override
  String toString() => 'RatePoint(${date.toIso8601String().substring(0, 10)}, $value)';
}

/// Normalises a moment to a date-only key (UTC midnight of the same calendar day).
DateTime dateOnly(DateTime value) => DateTime.utc(value.year, value.month, value.day);
