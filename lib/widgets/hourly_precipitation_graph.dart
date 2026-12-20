import 'chart_values.dart';
import 'package:intl/intl.dart';
import '../l10n/weather_format.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/weather_model.dart';
import '../widgets/glass_container.dart';
import '../l10n/app_localizations.dart';

class HourlyPrecipitationGraph extends StatelessWidget {
  final List<HourlyForecast> next24Hours;

  const HourlyPrecipitationGraph({super.key, required this.next24Hours});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    if (next24Hours.isEmpty) return const SizedBox.shrink();
    final time = DateFormat.Hm(t.localeName);
    final peak = next24Hours.reduce((a, b) => a.pop >= b.pop ? a : b);
    return GlassContainer(
      opacity: .06,
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  t.precipitationForecast,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${next24Hours.length * 3} h',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100, // Percentage
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => Colors.black87,
                    fitInsideHorizontally: true,
                    tooltipPadding: const EdgeInsets.all(8),
                    tooltipMargin: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final hour = next24Hours[groupIndex];
                      final popPercent = (hour.pop * 100).round();
                      return BarTooltipItem(
                        '${time.format(hour.dateTime)}\n${t.precipTooltip} · ${t.percent(popPercent)}',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() % 3 != 0) return const SizedBox();
                        final hour = next24Hours[value.toInt()];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            time.format(hour.dateTime),
                            style: TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        );
                      },
                      reservedSize: 36,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          t.percent(value),
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        );
                      },
                      reservedSize: 46,
                      interval: 25,
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.white.withOpacity(0.1),
                      strokeWidth: 1,
                    );
                  },
                ),
                borderData: FlBorderData(show: false),
                barGroups: next24Hours.asMap().entries.map((entry) {
                  final popPercent = entry.value.pop * 100;
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: popPercent,
                        color: const Color(0xff85ddff),
                        width: 12,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${t.peakRain} · ${t.percent(peak.pop * 100)}${peak.pop == 0 ? '' : ' · ${time.format(peak.dateTime)}'}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          ChartValues(
            onDark: true,
            rows: [
              for (final slot in next24Hours)
                (
                  DateFormat.MMMEd(t.localeName).add_Hm().format(slot.dateTime),
                  t.percent(slot.pop * 100),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
