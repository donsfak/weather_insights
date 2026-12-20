import '../widgets/chart_values.dart';
import '../l10n/weather_format.dart';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../managers/settings_manager.dart';
import '../models/weather_model.dart';

class AdvancedChartsScreen extends StatelessWidget {
  final WeatherModel weatherData;
  final bool demo;
  const AdvancedChartsScreen({
    super.key,
    required this.weatherData,
    this.demo = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final slots = weatherData.hourly;
    final timeLabel = weatherData.offsetSeconds == null ? 'UTC' : t.localTime;
    final nextDay = weatherData.next24Hours;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(demo ? t.sample : t.advancedAnalytics),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: t.hourlyForecast),
              Tab(text: t.radar),
              Tab(text: t.dayVsNight),
              Tab(text: t.temperatureHeatmap),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: TabBarView(
                children: [
                  for (final view in <Widget>[
                    if (slots.isEmpty)
                      Text(t.noDataAvailable)
                    else
                      _Trends(slots: slots, timeLabel: timeLabel),
                    if (weatherData.daily.isEmpty)
                      Text(t.noDataAvailable)
                    else
                      _Radar(day: weatherData.daily.first),
                    _Comparison(hours: nextDay, timeLabel: timeLabel),
                    _Heatmap(days: weatherData.daily),
                  ])
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Card.filled(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: view,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Trends extends StatefulWidget {
  final List<HourlyForecast> slots;
  final String timeLabel;
  const _Trends({required this.slots, required this.timeLabel});
  @override
  State<_Trends> createState() => _TrendsState();
}

class _TrendsState extends State<_Trends> {
  final visible = {0, 1, 2};
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final units = SettingsManager();
    final scheme = Theme.of(context).colorScheme;
    final slots = widget.slots;
    final series = [
      (
        t.temperature,
        units.tempUnit,
        scheme.primary,
        slots.map((h) => units.convertTemp(h.temp)).toList(),
      ),
      (
        t.humidity,
        '%',
        scheme.tertiary,
        slots.map((h) => h.humidity.toDouble()).toList(),
      ),
      (
        t.wind,
        units.speedUnit,
        scheme.error,
        slots.map((h) => units.convertSpeed(h.wind)).toList(),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Text(
          '${t.multiParameterAnalysis} · ${widget.timeLabel}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final (index, item) in series.indexed)
              FilterChip(
                label: Text(item.$1),
                selected: visible.contains(index),
                onSelected: (on) => setState(() {
                  if (on) {
                    visible.add(index);
                  } else if (visible.length > 1) {
                    visible.remove(index);
                  }
                }),
              ),
          ],
        ),
        for (final (index, (label, unit, color, values)) in series.indexed)
          if (visible.contains(index)) ...[
            const Divider(),
            Text(
              '$label · $unit',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
            Text(
              '${[t.avgTemp, t.avgHumidity, t.avgWind][index]}  ${t.number(values.reduce((a, b) => a + b) / values.length)} $unit',
            ),
            SizedBox(
              height: 168,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      getTooltipColor: (_) => const Color(0xff0b2134),
                      getTooltipItems: (spots) => [
                        for (final spot in spots)
                          LineTooltipItem(
                            '${t.number(spot.y)} $unit',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                  minY: values.reduce(math.min) - 1,
                  maxY: values.reduce(math.max) + 1,
                  gridData: const FlGridData(drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                        getTitlesWidget: (value, meta) => Text(
                          t.number(value, value == value.round() ? 0 : 1),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        interval: math
                            .max(1, (slots.length / 3).ceil())
                            .toDouble(),
                        maxIncluded: false,
                        getTitlesWidget: (x, meta) {
                          final slot = slots[x.toInt()];
                          return Text(
                            DateFormat(
                              t.localeName == 'fr'
                                  ? 'dd/MM\nHH:mm'
                                  : 'MM/dd\nHH:mm',
                            ).format(slot.dateTime),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium,
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      color: color,
                      barWidth: 3,
                      dotData: FlDotData(show: values.length == 1),
                      spots: [
                        for (final (i, value) in values.indexed)
                          FlSpot(i.toDouble(), value),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            ChartValues(
              rows: [
                for (final (i, value) in values.indexed)
                  (
                    DateFormat.MMMEd(
                      t.localeName,
                    ).add_Hm().format(slots[i].dateTime),
                    '${t.number(value)} $unit',
                  ),
              ],
            ),
          ],
      ],
    );
  }
}

class _Radar extends StatelessWidget {
  final DailyForecast day;
  const _Radar({required this.day});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final units = SettingsManager();
    final scheme = Theme.of(context).colorScheme;
    final axes = [
      (
        t.temperature,
        '${t.number(units.convertTemp(day.temp))}${units.tempUnit}',
        (day.temp + 40) / 90,
      ),
      (t.humidity, t.percent(day.humidity), day.humidity / 100),
      (
        t.wind,
        '${t.number(units.convertSpeed(day.wind))} ${units.speedUnit}',
        day.wind / 30,
      ),
      (t.pressure, '${day.pressure} hPa', (day.pressure - 900) / 200),
      (t.clouds, t.percent(day.cloudiness), day.cloudiness / 100),
    ];
    return Column(
      spacing: 12,
      children: [
        Text(t.weatherRadar, style: Theme.of(context).textTheme.titleLarge),
        SizedBox(
          height: 240,
          child: RadarChart(
            RadarChartData(
              radarShape: RadarShape.polygon,
              ticksTextStyle: const TextStyle(color: Colors.transparent),
              radarBorderData: BorderSide(color: scheme.outlineVariant),
              tickBorderData: BorderSide(color: scheme.outlineVariant),
              gridBorderData: BorderSide(color: scheme.outlineVariant),
              getTitle: (index, angle) => RadarChartTitle(text: '${index + 1}'),
              titleTextStyle: TextStyle(color: scheme.onSurface),
              dataSets: [
                RadarDataSet(
                  fillColor: Colors.transparent,
                  borderColor: Colors.transparent,
                  entryRadius: 0,
                  dataEntries: [
                    for (final _ in axes) const RadarEntry(value: 100),
                  ],
                ),
                RadarDataSet(
                  borderColor: scheme.primary,
                  fillColor: scheme.primary.withValues(alpha: .22),
                  dataEntries: [
                    for (final axis in axes)
                      RadarEntry(value: 100 * axis.$3.clamp(0.0, 1.0)),
                  ],
                ),
              ],
            ),
          ),
        ),
        for (final (i, axis) in axes.indexed)
          Wrap(
            spacing: 16,
            children: [
              Text('${i + 1} · ${axis.$1}'),
              Text(
                axis.$2,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
      ],
    );
  }
}

class _Comparison extends StatelessWidget {
  final List<HourlyForecast> hours;
  final String timeLabel;
  const _Comparison({required this.hours, required this.timeLabel});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final units = SettingsManager();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Text(t.dayVsNight, style: Theme.of(context).textTheme.titleLarge),
        for (final daytime in [true, false])
          Builder(
            builder: (_) {
              final items = hours
                  .where(
                    (h) =>
                        (h.dateTime.hour >= 6 && h.dateTime.hour < 18) ==
                        daytime,
                  )
                  .toList();
              final temp = items.fold(0.0, (a, h) => a + h.temp);
              final humidity = items.fold(0, (a, h) => a + h.humidity);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  const Divider(),
                  Icon(
                    daytime
                        ? Icons.wb_sunny_outlined
                        : Icons.nightlight_outlined,
                  ),
                  Text(
                    daytime
                        ? '${t.day} · 06–18 · $timeLabel'
                        : '${t.night} · 18–06 · $timeLabel',
                  ),
                  if (items.isEmpty)
                    Text(t.noDataAvailable)
                  else ...[
                    Text(
                      '${t.avgTemp}  ${t.number(units.convertTemp(temp / items.length))}${units.tempUnit}',
                    ),
                    Text(
                      '${t.avgHumidity}  ${t.percent(humidity / items.length)}',
                    ),
                    LinearProgressIndicator(
                      value: humidity / items.length / 100,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Heatmap extends StatelessWidget {
  final List<DailyForecast> days;
  const _Heatmap({required this.days});
  @override
  Widget build(BuildContext context) {
    final units = SettingsManager();
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          '${t.temperature} · ${units.tempUnit}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text('Min   /   ${t.avgTemp}   /   Max'),
        for (final day in days) ...[
          Text(
            DateFormat.MMMEd(
              Localizations.localeOf(context).languageCode,
            ).format(day.date),
          ),
          Row(
            spacing: 4,
            children: [
              for (final temp in [day.minTemp, day.temp, day.maxTemp])
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Color.lerp(
                        const Color(0xff225fa5),
                        const Color(0xffb64423),
                        ((temp + 5) / 40).clamp(0.0, 1.0),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${units.convertTemp(temp).round()}°',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
