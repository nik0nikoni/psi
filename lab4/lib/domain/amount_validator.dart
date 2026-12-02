enum AmountError { none, empty, notANumber, notPositive, tooLarge, tooManyDecimals }

class AmountValidation {
  const AmountValidation.valid(this.amount) : error = AmountError.none;

  const AmountValidation.invalid(this.error) : amount = 0;

  final double amount;
  final AmountError error;

  bool get isValid => error == AmountError.none;
}

/// Accepts a positive number with a comma or a dot as decimal separator.
class AmountValidator {
  const AmountValidator();

  static const maxIntegerDigits = 15;
  static const maxFractionDigits = 4;

  static final _number = RegExp(r'^(-?)(\d*)(?:[.,](\d*))?$');

  AmountValidation validate(String? input) {
    final text = (input ?? '').trim();
    if (text.isEmpty) {
      return const AmountValidation.invalid(AmountError.empty);
    }

    final match = _number.firstMatch(text);
    final integerPart = match?.group(2) ?? '';
    final fractionPart = match?.group(3) ?? '';
    if (match == null || (integerPart.isEmpty && fractionPart.isEmpty)) {
      return const AmountValidation.invalid(AmountError.notANumber);
    }

    final negative = match.group(1)!.isNotEmpty;
    final value = double.parse('${integerPart.isEmpty ? '0' : integerPart}.${fractionPart.isEmpty ? '0' : fractionPart}');
    if (negative || value == 0) {
      return const AmountValidation.invalid(AmountError.notPositive);
    }

    final significantInteger = integerPart.replaceFirst(RegExp(r'^0+'), '');
    if (significantInteger.length > maxIntegerDigits) {
      return const AmountValidation.invalid(AmountError.tooLarge);
    }

    if (fractionPart.replaceFirst(RegExp(r'0+$'), '').length > maxFractionDigits) {
      return const AmountValidation.invalid(AmountError.tooManyDecimals);
    }

    return AmountValidation.valid(value);
  }
}
