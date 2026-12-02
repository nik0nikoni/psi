import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../domain/models.dart';
import '../domain/period_statistics.dart';
import 'comparison_controller.dart';
import 'formatting.dart';
import 'widgets.dart';

/// Chart and statistics of the chosen pair for the controller's period.
class ComparisonScreen extends StatelessWidget {
  const ComparisonScreen({super.key, required this.controller, required this.title});

  final ComparisonController controller;
  final String title;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final stats = controller.statistics;
        final textTheme = Theme.of(context).textTheme;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (controller.isLoading) const LinearProgressIndicator(key: Key('loading')),
              Text(title, style: textTheme.titleLarge),
              Text(controller.periodText, key: const Key('periodText'), style: textTheme.bodySmall),
              const SizedBox(height: 12),
              MessageBanner(key: const Key('offlineNotice'), text: controller.offlineNotice),
              CurrencyPairPicker(
                key: ValueKey('${controller.fromCode}-${controller.toCode}-${controller.currencies.length}'),
                currencies: controller.currencies,
                fromCode: controller.fromCode,
                toCode: controller.toCode,
                onFromChanged: controller.setFrom,
                onToChanged: controller.setTo,
                onSwap: controller.swap,
              ),
              const SizedBox(height: 16),
              if (stats == null) ...[
                MessageBanner(key: const Key('emptyMessage'), text: controller.emptyMessage, isError: true),
                if (controller.history != null)
                  OutlinedButton(
                    key: const Key('retryButton'),
                    onPressed: controller.isLoading ? null : controller.load,
                    child: const Text('Повторить'),
                  ),
              ] else ...[
                Text('Курс 1 ${controller.fromCode} в ${controller.toCode}', style: textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(height: 220, child: RateChart(key: const Key('rateChart'), points: controller.series)),
                const SizedBox(height: 16),
                TrendBadge(stats: stats),
                const SizedBox(height: 12),
                _StatisticsTable(stats: stats, toCode: controller.toCode),
                const SizedBox(height: 8),
                Text('Дней с курсом: ${stats.count}. Источник: ${Fmt.sourceName}', style: textTheme.bodySmall),
              ],
            ],
          ),
        );
      },
    );
  }
}

class TrendBadge extends StatelessWidget {
  const TrendBadge({super.key, required this.stats});

  final PeriodStatistics stats;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (stats.trend) {
      Trend.up => (Icons.trending_up, Colors.green.shade700),
      Trend.down => (Icons.trending_down, Colors.red.shade700),
      Trend.flat => (Icons.trending_flat, Colors.blueGrey),
    };
    return Row(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(width: 8),
        Text(
          'Тенденция: ${Fmt.trend(stats.trend)}',
          key: const Key('trendText'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _StatisticsTable extends StatelessWidget {
  const _StatisticsTable({required this.stats, required this.toCode});

  final PeriodStatistics stats;
  final String toCode;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Минимум', '${Fmt.rate(stats.min)} $toCode', 'minValue'),
      ('Максимум', '${Fmt.rate(stats.max)} $toCode', 'maxValue'),
      ('Среднее', '${Fmt.rate(stats.average)} $toCode', 'averageValue'),
      ('Изменение', '${Fmt.signedRate(stats.change, scale: stats.max)} $toCode', 'changeValue'),
      ('Изменение, %', Fmt.percent(stats.changePercent), 'changePercentValue'),
      ('Первый день', '${Fmt.date(stats.first.date)}: ${Fmt.rate(stats.first.value)}', 'firstValue'),
      ('Последний день', '${Fmt.date(stats.last.date)}: ${Fmt.rate(stats.last.value)}', 'lastValue'),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (final (label, value, key) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(label)),
                    Text(value, key: Key(key), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Line chart of daily values; x is the day offset from the first point so gaps (weekends) stay visible.
class RateChart extends StatelessWidget {
  const RateChart({super.key, required this.points});

  final List<RatePoint> points;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final start = points.first.date;
    final dateInterval = points.length > 10 ? 7.0 : 1.0;
    double x(RatePoint point) => point.date.difference(start).inDays.toDouble();
    final values = points.map((point) => point.value);
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    // A flat series still needs some vertical room to be drawn.
    final padding = max == min ? (max.abs() * 0.01 + 0.0001) : (max - min) * 0.15;

    return LineChart(
      LineChartData(
        minY: min - padding,
        maxY: max + padding,
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 64,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(Fmt.rate(value, scale: max), style: const TextStyle(fontSize: 10)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: dateInterval,
              // fl_chart always adds a label at the right edge; off-grid edge labels overlap their neighbour.
              getTitlesWidget: (value, meta) => value % dateInterval != 0
                  ? const SizedBox.shrink()
                  : SideTitleWidget(
                      meta: meta,
                      child: Text(
                        Fmt.shortDate(start.add(Duration(days: value.round()))),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${Fmt.date(start.add(Duration(days: spot.x.round())))}\n${Fmt.rate(spot.y)}',
                  const TextStyle(color: Colors.white),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [for (final point in points) FlSpot(x(point), point.value)],
            color: color,
            barWidth: 3,
            dotData: FlDotData(show: points.length <= 10),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
          ),
        ],
      ),
    );
  }
}
