import 'package:flutter/foundation.dart';

import '../domain/amount_validator.dart';
import '../domain/conversion.dart';
import '../domain/models.dart';
import '../domain/rate_service.dart';
import 'formatting.dart';

/// State of the converter screen.
class ConverterController extends ChangeNotifier {
  ConverterController({
    required this._rateService,
    this.converter = const CurrencyConverter(),
    this.validator = const AmountValidator(),
  });

  static const defaultFrom = 'EUR';
  static const defaultTo = 'MDL';

  final RateService _rateService;
  final CurrencyConverter converter;
  final AmountValidator validator;

  bool isLoading = false;
  LatestRatesResult? lastLoad;
  String amount = '';
  String? fromCode;
  String? toCode;
  String resultText = '';
  String unitRatesText = '';
  String amountError = '';

  DailyRates? get rates => lastLoad?.rates;

  List<Currency> get currencies => rates?.currencies ?? const [];

  bool get canConvert => !isLoading && rates != null && amount.trim().isNotEmpty && fromCode != null && toCode != null;

  /// «Курс на … · Источник: …» for the rates in use.
  String get rateInfo => rates == null ? '' : 'Курс на ${Fmt.date(rates!.date)} · Источник: ${Fmt.sourceName}';

  /// Explains why the shown rates are not fresh rates for today; empty when they are.
  String get notice {
    final load = lastLoad;
    if (load == null || load.rates == null) {
      return '';
    }
    final parts = <String>[
      if (load.fromCache)
        'Нет связи с источником (${load.error}). Показан сохранённый курс, данные актуальны на ${Fmt.date(load.rates!.date)}.'
      else if (load.isOtherDate)
        'На ${Fmt.date(load.requestedDate)} курс ещё не опубликован, показан курс на ${Fmt.date(load.rates!.date)}.',
      if (load.storeError != null) 'Курс не сохранён в кэш: ${load.storeError}.',
    ];
    return parts.join('\n');
  }

  /// Message when no rates are available at all.
  String get error {
    final load = lastLoad;
    if (load == null || load.rates != null) {
      return '';
    }
    return 'Не удалось получить курсы: ${load.error}. Проверьте подключение и нажмите «Повторить».';
  }

  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    try {
      lastLoad = await _rateService.loadLatest();
    } on Object catch (exception) {
      lastLoad = LatestRatesResult(requestedDate: _rateService.today, error: 'непредвиденная ошибка ($exception)');
    }
    isLoading = false;
    _keepSelection();
    _clearResult();
    notifyListeners();
  }

  void setAmount(String value) {
    amount = value;
    notifyListeners();
  }

  void setFrom(String? code) {
    fromCode = code;
    _clearResult();
    notifyListeners();
  }

  void setTo(String? code) {
    toCode = code;
    _clearResult();
    notifyListeners();
  }

  void swap() {
    final previousFrom = fromCode;
    fromCode = toCode;
    toCode = previousFrom;
    _clearResult();
    notifyListeners();
  }

  void convert() {
    if (!canConvert) {
      return;
    }
    final validation = validator.validate(amount);
    if (!validation.isValid) {
      _clearResult();
      amountError = Fmt.amountError(validation.error);
      notifyListeners();
      return;
    }

    final from = rates!.find(fromCode!)!;
    final to = rates!.find(toCode!)!;
    final result = converter.convert(validation.amount, from, to);
    amountError = '';
    resultText = '${Fmt.input(result.amount)} ${from.code} = ${Fmt.money(result.converted)} ${to.code}';
    unitRatesText =
        '1 ${from.code} = ${Fmt.rate(result.directRate)} ${to.code} · 1 ${to.code} = ${Fmt.rate(result.reverseRate)} ${from.code}';
    notifyListeners();
  }

  void _keepSelection() {
    final available = rates;
    if (available == null) {
      return;
    }
    fromCode = available.find(fromCode ?? defaultFrom)?.code ?? available.currencies.first.code;
    toCode = available.find(toCode ?? defaultTo)?.code ?? available.currencies.first.code;
  }

  void _clearResult() {
    resultText = '';
    unitRatesText = '';
  }
}
