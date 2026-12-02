import 'package:currency_trends/domain/conversion.dart';
import 'package:currency_trends/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  const converter = CurrencyConverter();

  test('foreign currency to MDL multiplies by the rate', () {
    final result = converter.convert(100, eur, Currency.mdl);

    expect(result.converted, closeTo(2015.0, 1e-9));
    expect(result.directRate, closeTo(20.15, 1e-12));
    expect(result.reverseRate, closeTo(1 / 20.15, 1e-12));
  });

  test('MDL to foreign currency divides by the rate (reverse direction)', () {
    final result = converter.convert(2015, Currency.mdl, eur);

    expect(result.converted, closeTo(100.0, 1e-9));
  });

  test('cross rate goes through MDL', () {
    final result = converter.convert(100, usd, eur);

    expect(result.converted, closeTo(100 * 18.4524 / 20.15, 1e-9));
  });

  test('nominal of 100 units is taken into account', () {
    final result = converter.convert(10000, huf, Currency.mdl);

    expect(result.converted, closeTo(546.5, 1e-9));
  });

  test('same currency returns the amount with rate 1', () {
    final result = converter.convert(123.45, eur, eur);

    expect(result.converted, 123.45);
    expect(result.directRate, 1);
    expect(result.reverseRate, 1);
  });

  test('round trip returns the original amount', () {
    final there = converter.convert(1234.56, huf, usd).converted;
    final back = converter.convert(there, usd, huf).converted;

    expect(back, closeTo(1234.56, 0.01));
  });

  test('non-positive amount is rejected', () {
    expect(() => converter.convert(0, eur, usd), throwsArgumentError);
    expect(() => converter.convert(-1, eur, usd), throwsArgumentError);
  });

  test('pairRate is the price of one unit of the first currency in the second', () {
    expect(CurrencyConverter.pairRate(eur, Currency.mdl), closeTo(20.15, 1e-12));
    expect(CurrencyConverter.pairRate(huf, Currency.mdl), closeTo(0.05465, 1e-12));
    expect(CurrencyConverter.pairRate(eur, eur), 1);
  });
}
