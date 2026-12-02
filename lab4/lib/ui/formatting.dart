import 'package:intl/intl.dart';

import '../domain/amount_validator.dart';
import '../domain/models.dart';
import '../domain/period_statistics.dart';

/// Russian texts and number formats shared by the screens.
abstract final class Fmt {
  static const sourceName = 'Национальный банк Молдовы (bnm.md)';

  static final _money = NumberFormat('#,##0.00', 'ru');
  static final _small = NumberFormat('#,##0.0000', 'ru');
  static final _rate = NumberFormat('#,##0.0000', 'ru');
  static final _input = NumberFormat('#,##0.####', 'ru');
  static final _percent = NumberFormat('+#,##0.00;-#,##0.00', 'ru');

  static String date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  static String shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';

  static String money(double value) => (value.abs() < 1 ? _small : _money).format(value);

  static String input(double value) => _input.format(value);

  /// Rates of pairs differ by orders of magnitude (MDL → EUR ≈ 0.05, EUR → MDL ≈ 20), so tiny rates get more digits.
  /// [scale] is a typical value of the pair: a small change of a large rate keeps the rate's 4 digits.
  static String rate(double value, {double? scale}) {
    final reference = (scale ?? value).abs();
    if (reference != 0 && reference < 0.01) {
      return NumberFormat('#,##0.000000', 'ru').format(value);
    }
    return _rate.format(value);
  }

  static String signedRate(double value, {double? scale}) => '${value > 0 ? '+' : ''}${rate(value, scale: scale)}';

  static String percent(double value) => '${_percent.format(value)} %';

  static String trend(Trend trend) => switch (trend) {
        Trend.up => 'Рост',
        Trend.down => 'Падение',
        Trend.flat => 'Без изменений',
      };

  static String currency(Currency currency) => '${currency.code} — ${currency.name}';

  static String amountError(AmountError error) => switch (error) {
        AmountError.none => '',
        AmountError.empty => 'Введите сумму.',
        AmountError.notANumber => 'Сумма должна быть числом, например 100 или 12,5.',
        AmountError.notPositive => 'Сумма должна быть больше нуля.',
        AmountError.tooLarge => 'Слишком большая сумма (не более 15 цифр в целой части).',
        AmountError.tooManyDecimals => 'Не более 4 знаков после запятой.',
      };
}
