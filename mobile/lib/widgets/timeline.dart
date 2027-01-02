/// Messages of a run as dots: when they arrived, and which score they got. Pinch to zoom, tap a dot for details.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../api/models.dart';
import '../texts.dart';
import '../theme.dart';
import 'analysis.dart';

class Timeline extends StatelessWidget {
  const Timeline({required this.items, required this.shown, required this.hours, required this.settings, required this.onTap, super.key});
  final List<RunItem> items;
  final int shown; // the first messages, which have arrived so far
  final int hours;
  final RunSettings settings;
  final ValueChanged<RunItem> onTap;

  static const _noScore = -9.0; // dots without a score are in the grey strip under 0

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final style = Theme.of(context).textTheme.bodySmall!;
    // How much larger the user wants this text. New Android versions enlarge small text more than large text.
    final scale = MediaQuery.textScalerOf(context).scale(style.fontSize!) / style.fontSize!;
    final arrived = items.take(shown).toList();
    List<RunItem> of(Label label) => [for (final item in arrived) if (item.label == label) item];
    final series = {Label.ham: (of(Label.ham), AppColors.normal), Label.spam: (of(Label.spam), AppColors.spam)};

    HorizontalLine threshold(double at, Alignment side) => HorizontalLine(
      y: 100 * at,
      color: AppColors.soft,
      strokeWidth: 1.2,
      dashArray: [5, 4],
      label: HorizontalLineLabel(show: true, alignment: side, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2), style: style, labelResolver: (line) => '${line.y.round()}'),
    );
    AxisTitles side(double interval, double size, Widget Function(double, TitleMeta) text, {String? name}) => AxisTitles(
      axisNameWidget: name == null ? null : Text(name, style: style),
      axisNameSize: name == null ? 0 : 20 * scale,
      sideTitles: SideTitles(showTitles: true, interval: interval, reservedSize: size * scale, getTitlesWidget: text),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 18,
          children: [
            for (final MapEntry(:key, value: (_, color)) in series.entries)
              LegendItem(key == Label.ham ? t.dotNormal : t.dotSpam, mark: CircleAvatar(radius: 5, backgroundColor: color)),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          label: t.timelineMeaning(shown, items.length),
          excludeSemantics: true,
          child: SizedBox(
            height: 186 + 44 * scale,
            child: LineChart(
              duration: Duration.zero,
              transformationConfig: const FlTransformationConfig(scaleAxis: FlScaleAxis.horizontal, maxScale: 10),
              LineChartData(
                minX: 0,
                maxX: hours.toDouble(),
                minY: -16,
                maxY: 104,
                clipData: const FlClipData.horizontal(),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(border: const Border(left: BorderSide(color: AppColors.line), bottom: BorderSide(color: AppColors.line))),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: side(scale > 1.4 ? 50 : 20, 32, (value, meta) => value < 0 || value > 100 ? const SizedBox.shrink() : SideTitleWidget(meta: meta, child: Text('${value.round()}', style: style))),
                  bottomTitles: side(1, 28, (value, meta) => SideTitleWidget(meta: meta, child: Text(meta.formattedValue, style: style)), name: t.simulatedHours),
                ),
                rangeAnnotations: RangeAnnotations(horizontalRangeAnnotations: [HorizontalRangeAnnotation(y1: -16, y2: -3, color: AppColors.noneTint)]),
                extraLinesData: ExtraLinesData(
                  extraLinesOnTop: false,
                  horizontalLines: [threshold(settings.high, Alignment.bottomRight), if (settings.low < settings.high) threshold(settings.low, Alignment.topRight)],
                ),
                lineBarsData: [
                  for (final (list, color) in series.values)
                    LineChartBarData(
                      spots: [for (final item in list) FlSpot(item.atSeconds / 3600, item.score?.toDouble() ?? _noScore)],
                      color: Colors.transparent, // only the dots
                      dotData: FlDotData(getDotPainter: (_, _, _, _) => FlDotCirclePainter(radius: 5, color: color, strokeColor: Colors.white, strokeWidth: 1.3)),
                    ),
                ],
                lineTouchData: LineTouchData(
                  handleBuiltInTouches: false,
                  touchSpotThreshold: 26,
                  distanceCalculator: (touch, spot) => (touch - spot).distance,
                  touchCallback: (event, response) {
                    final touched = response?.lineBarSpots;
                    if (event is! FlTapUpEvent || touched == null || touched.isEmpty) return;
                    final nearest = touched.reduce((a, b) => a.distance <= b.distance ? a : b);
                    onTap(series.values.elementAt(nearest.barIndex).$1[nearest.spotIndex]);
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text('${t.timelineHelp} ${t.greyStrip}', style: style),
      ],
    );
  }
}
