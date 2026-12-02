import 'package:flutter/foundation.dart';

import '../domain/models.dart';
import '../domain/period_statistics.dart';
import '../domain/rate_service.dart';
import 'formatting.dart';

/// State of a comparison screen ("Неделя" — 7 days, "Месяц" — 30 days).
class ComparisonController extends ChangeNotifier {
  ComparisonController({
    required this._rateService,
    required this.dayCount,
    this.calculator = const StatisticsCalculator(),
  });

  final RateService _rateService;
  final int dayCount;
  final StatisticsCalculator calculator;

  bool isLoading = false;
  HistoryResult? history;
  String fromCode = 'EUR';
  String toCode = 'MDL';

  /// Currencies of the newest day in the period.
  List<Currency> get currencies => history?.days.lastOrNull?.currencies ?? const [];

  List<RatePoint> get series => history?.series(fromCode, toCode) ?? const [];

  PeriodStatistics? get statistics => calculator.calculate(series);

  String get periodText {
    final result = history;
    return result == null ? '' : 'Период: ${Fmt.date(result.from)} — ${Fmt.date(result.to)}';
  }

  /// Shown when the source failed and stored days are displayed.
  String get offlineNotice {
    final result = history;
    if (result == null || !result.fromCache) {
      return '';
    }
    final asOf = result.dataAsOf;
    return asOf == null
        ? ''
        : 'Нет связи с источником (${result.error}). Показаны сохранённые данные, актуальны на ${Fmt.date(asOf)}.';
  }

  /// Shown instead of the chart when there is nothing to show.
  String get emptyMessage {
    final result = history;
    if (result == null || series.isNotEmpty) {
      return '';
    }
    if (result.days.isEmpty) {
      return result.fromCache
          ? 'Нет связи с источником (${result.error}) и нет сохранённых данных за этот период. Нажмите «Повторить».'
          : 'Нет опубликованных курсов за этот период.';
    }
    return 'Нет данных по паре $fromCode/$toCode за этот период.';
  }

  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    try {
      history = await _rateService.loadHistory(dayCount);
    } on Object catch (exception) {
      final today = _rateService.today;
      history = HistoryResult(
        from: today.subtract(Duration(days: dayCount - 1)),
        to: today,
        days: const [],
        fromCache: true,
        error: 'непредвиденная ошибка ($exception)',
      );
    }
    isLoading = false;
    notifyListeners();
  }

  void setFrom(String? code) {
    if (code != null) {
      fromCode = code;
      notifyListeners();
    }
  }

  void setTo(String? code) {
    if (code != null) {
      toCode = code;
      notifyListeners();
    }
  }

  void swap() {
    final previousFrom = fromCode;
    fromCode = toCode;
    toCode = previousFrom;
    notifyListeners();
  }
}
