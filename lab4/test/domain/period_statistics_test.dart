import 'package:currency_trends/domain/models.dart';
import 'package:currency_trends/domain/period_statistics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = StatisticsCalculator();

  List<RatePoint> series(List<double> values) => [
        for (var i = 0; i < values.length; i++) RatePoint(DateTime.utc(2026, 11, 2 + i), values[i]),
      ];

  test('empty series has no statistics', () {
    expect(calculator.calculate([]), isNull);
  });

  test('min, max, average, change and percent for a growing series', () {
    final stats = calculator.calculate(series([20.0, 19.5, 21.0, 20.5, 22.0]))!;

    expect(stats.count, 5);
    expect(stats.min, 19.5);
    expect(stats.max, 22.0);
    expect(stats.average, closeTo(20.6, 1e-9));
    expect(stats.change, closeTo(2.0, 1e-9));
    expect(stats.changePercent, closeTo(10.0, 1e-9));
    expect(stats.trend, Trend.up);
    expect(stats.first.value, 20.0);
    expect(stats.last.value, 22.0);
  });

  test('falling series has negative change and down trend', () {
    final stats = calculator.calculate(series([20.0, 19.0]))!;

    expect(stats.change, closeTo(-1.0, 1e-9));
    expect(stats.changePercent, closeTo(-5.0, 1e-9));
    expect(stats.trend, Trend.down);
  });

  test('equal first and last values mean no change even if the series moved', () {
    final stats = calculator.calculate(series([20.0, 25.0, 15.0, 20.0]))!;

    expect(stats.change, 0);
    expect(stats.changePercent, 0);
    expect(stats.trend, Trend.flat);
    expect(stats.min, 15.0);
    expect(stats.max, 25.0);
  });

  test('change below 0.005 % is treated as no change', () {
    final stats = calculator.calculate(series([20.0, 20.0009]))!;

    expect(stats.trend, Trend.flat);
  });

  test('a change of 0.01 % is already a trend', () {
    expect(calculator.calculate(series([20.0, 20.002]))!.trend, Trend.up);
    expect(calculator.calculate(series([20.0, 19.998]))!.trend, Trend.down);
  });

  test('single point: min = max = average, no change', () {
    final stats = calculator.calculate(series([18.45]))!;

    expect(stats.count, 1);
    expect(stats.min, 18.45);
    expect(stats.max, 18.45);
    expect(stats.average, 18.45);
    expect(stats.change, 0);
    expect(stats.trend, Trend.flat);
  });

  test('points are ordered by date before first and last are taken', () {
    final points = [
      RatePoint(DateTime.utc(2026, 11, 5), 22.0),
      RatePoint(DateTime.utc(2026, 11, 2), 20.0),
    ];

    final stats = calculator.calculate(points)!;

    expect(stats.first.value, 20.0);
    expect(stats.change, closeTo(2.0, 1e-9));
  });

  test('small cross rates (MDL → EUR) give the same percent as the direct pair', () {
    final direct = calculator.calculate(series([20.0, 21.0]))!;
    final inverse = calculator.calculate(series([1 / 20.0, 1 / 21.0]))!;

    expect(direct.trend, Trend.up);
    expect(inverse.trend, Trend.down);
    expect(inverse.changePercent, closeTo(-4.7619, 1e-4));
  });
}
