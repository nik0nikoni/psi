import 'models.dart';

enum Trend { up, down, flat }

/// Summary of an indicator over a period, shown on the comparison screens.
class PeriodStatistics {
  const PeriodStatistics({
    required this.count,
    required this.first,
    required this.last,
    required this.min,
    required this.max,
    required this.average,
    required this.change,
    required this.changePercent,
    required this.trend,
  });

  final int count;
  final RatePoint first;
  final RatePoint last;
  final double min;
  final double max;
  final double average;

  /// Last value minus first value, in units of the indicator.
  final double change;

  /// [change] relative to the first value, in percent.
  final double changePercent;
  final Trend trend;
}

class StatisticsCalculator {
  const StatisticsCalculator();

  /// The change is shown in percent with 2 decimals; a change that rounds to 0,00 % is "no change".
  /// Percent is used instead of absolute units because cross rates differ by orders of magnitude.
  static const trendPercentDecimals = 2;

  /// Returns `null` for an empty series: there is nothing to compare.
  PeriodStatistics? calculate(List<RatePoint> points) {
    if (points.isEmpty) {
      return null;
    }

    final ordered = [...points]..sort((a, b) => a.date.compareTo(b.date));
    final values = ordered.map((point) => point.value).toList();
    final first = ordered.first;
    final last = ordered.last;
    final change = last.value - first.value;
    final changePercent = first.value == 0 ? 0.0 : change / first.value * 100;

    return PeriodStatistics(
      count: ordered.length,
      first: first,
      last: last,
      min: values.reduce((a, b) => a < b ? a : b),
      max: values.reduce((a, b) => a > b ? a : b),
      average: values.reduce((a, b) => a + b) / values.length,
      change: change,
      changePercent: changePercent,
      trend: _trendOf(changePercent),
    );
  }

  static Trend _trendOf(double changePercent) {
    final rounded = double.parse(changePercent.toStringAsFixed(trendPercentDecimals));
    if (rounded > 0) {
      return Trend.up;
    }
    if (rounded < 0) {
      return Trend.down;
    }
    return Trend.flat;
  }
}
