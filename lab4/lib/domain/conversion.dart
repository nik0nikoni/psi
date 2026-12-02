import 'models.dart';

class ConversionResult {
  const ConversionResult({
    required this.amount,
    required this.from,
    required this.to,
    required this.converted,
    required this.directRate,
    required this.reverseRate,
  });

  final double amount;
  final Currency from;
  final Currency to;
  final double converted;

  /// Price of one [from] unit in [to].
  final double directRate;

  /// Price of one [to] unit in [from].
  final double reverseRate;
}

/// Converts through MDL: every BNM rate is quoted in lei.
class CurrencyConverter {
  const CurrencyConverter();

  ConversionResult convert(double amount, Currency from, Currency to) {
    if (amount <= 0 || amount.isNaN || amount.isInfinite) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }

    if (from.code == to.code) {
      return ConversionResult(amount: amount, from: from, to: to, converted: amount, directRate: 1, reverseRate: 1);
    }

    final direct = pairRate(from, to);
    return ConversionResult(
      amount: amount,
      from: from,
      to: to,
      converted: amount * from.unitRate / to.unitRate,
      directRate: direct,
      reverseRate: to.unitRate / from.unitRate,
    );
  }

  /// Price of one [from] unit in [to] units.
  static double pairRate(Currency from, Currency to) => from.code == to.code ? 1 : from.unitRate / to.unitRate;
}
