import 'package:currency_trends/domain/amount_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = AmountValidator();

  group('valid amounts', () {
    const cases = {
      '100': 100.0,
      '12,5': 12.5,
      '12.5': 12.5,
      '  7 ': 7.0,
      '0,01': 0.01,
      ',5': 0.5,
      '5,': 5.0,
      '007': 7.0,
      '1.1234': 1.1234,
      '1.12340': 1.1234,
      '999999999999999': 999999999999999.0,
    };
    cases.forEach((input, expected) {
      test('"$input" → $expected', () {
        final result = validator.validate(input);
        expect(result.isValid, isTrue);
        expect(result.amount, expected);
      });
    });
  });

  void expectError(String? input, AmountError error) {
    final result = validator.validate(input);
    expect(result.isValid, isFalse, reason: input);
    expect(result.error, error, reason: input);
  }

  test('empty input', () {
    for (final input in [null, '', '   ']) {
      expectError(input, AmountError.empty);
    }
  });

  test('letters and malformed numbers', () {
    for (final input in ['abc', '12a', '1,2,3', '1.2.3', '1 000', '1e5', '+5', ',', '-', '--5']) {
      expectError(input, AmountError.notANumber);
    }
  });

  test('zero and negative numbers', () {
    for (final input in ['0', '0,00', '-5', '-0.5', '-1234567890123456789']) {
      expectError(input, AmountError.notPositive);
    }
  });

  test('more than 15 integer digits', () {
    expectError('1234567890123456', AmountError.tooLarge);
  });

  test('more than 4 decimals', () {
    expectError('1,12345', AmountError.tooManyDecimals);
  });
}
