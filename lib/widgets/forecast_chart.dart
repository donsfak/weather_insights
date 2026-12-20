import 'chart_values.dart';
import '../l10n/weather_format.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
// ignore_for_file: deprecated_member_use

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/weather_model.dart';
import '../managers/settings_manager.dart';

class ForecastChart extends StatelessWidget {
  final List<DailyForecast> dailyForecast;

  const ForecastChart({super.key, required this.dailyForecast});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return ValueListenableBuilder<bool>(
      valueListenable: SettingsManager().isCelsius,
      builder: (context, isCelsius, _) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .06),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.trend,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 18,
                children: [
                  for (final (label, color) in [
                    ('Min', const Color(0xff9fe8ff)),
                    ('Max', const Color(0xffffcd78)),
                  ])
                    Text(
                      '${label == 'Min' ? '┄' : '━'} $label ${SettingsManager().tempUnit}',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  height: 170,
                  child: LineChart(
                    LineChartData(
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          fitInsideHorizontally: true,
                          getTooltipColor: (_) => const Color(0xff0b2134),
                          getTooltipItems: (spots) => [
                            for (final spot in spots)
                              LineTooltipItem(
                                '${spot.barIndex == 0 ? 'Max' : 'Min'} ${t.number(spot.y)}${SettingsManager().tempUnit}',
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                      gridData: FlGridData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (meta.parentAxisSize < 260 && index.isOdd) {
                                return const SizedBox.shrink();
                              }
                              if (index >= 0 && index < dailyForecast.length) {
                                final date = dailyForecast[index].date;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    DateFormat(
                                      t.localeName == 'fr' ? 'dd/MM' : 'MM/dd',
                                    ).format(date),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox();
                            },
                            interval: 1,
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        // Max Temp Line
                        LineChartBarData(
                          spots: dailyForecast.asMap().entries.map((e) {
                            final temp = SettingsManager().convertTemp(
                              e.value.maxTemp,
                            );
                            return FlSpot(e.key.doubleValue, temp);
                          }).toList(),
                          isCurved: false,
                          color: const Color(0xffffcd78),
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: Colors.orangeAccent.withOpacity(0.1),
                          ),
                        ),
                        // Min Temp Line
                        LineChartBarData(
                          spots: dailyForecast.asMap().entries.map((e) {
                            final temp = SettingsManager().convertTemp(
                              e.value.minTemp,
                            );
                            return FlSpot(e.key.doubleValue, temp);
                          }).toList(),
                          isCurved: false,
                          color: const Color(0xff9fe8ff),
                          dashArray: [7, 5],
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: Colors.lightBlueAccent.withOpacity(0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ChartValues(
                onDark: true,
                rows: [
                  for (final d in dailyForecast)
                    (
                      DateFormat.MMMEd(t.localeName).format(d.date),
                      'Min ${SettingsManager().convertTemp(d.minTemp).round()}°   Max ${SettingsManager().convertTemp(d.maxTemp).round()}°',
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

extension on int {
  double get doubleValue => toDouble();
}
