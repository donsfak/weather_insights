import 'dart:math' as math;
import 'dart:async';
import '../l10n/weather_format.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../managers/settings_manager.dart';
import '../models/weather_model.dart';
import '../models/air_quality_model.dart';
import '../screens/advanced_charts_screen.dart';
import 'air_quality_card.dart';
import 'alert_banner.dart';
import 'clothing_recommendation_card.dart';
import 'forecast_chart.dart';
import 'hourly_precipitation_graph.dart';
import 'sky_scene.dart';
import 'uv_index_card.dart';

String _temp(double value) =>
    '${SettingsManager().convertTemp(value).round()}°';

class ForecastDashboard extends StatefulWidget {
  final WeatherModel data;
  final AirQualityModel? quality;
  final bool demo;
  final DateTime Function()? clock;
  final ValueChanged<WeatherAlert> onDismiss;
  final VoidCallback onRefresh;
  const ForecastDashboard({
    super.key,
    required this.data,
    required this.quality,
    required this.demo,
    this.clock,
    required this.onDismiss,
    required this.onRefresh,
  });
  @override
  State<ForecastDashboard> createState() => _ForecastDashboardState();
}

class _ForecastDashboardState extends State<ForecastDashboard> {
  Timer? _tick;
  late final AppLifecycleListener _lifecycle;
  DateTime get _now => (widget.clock?.call() ?? DateTime.now()).toUtc();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshTime);
    _scheduleTick();
  }

  @override
  void didUpdateWidget(ForecastDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleTick();
  }

  void _refreshTime() {
    setState(() {});
    _scheduleTick();
  }

  void _scheduleTick() {
    _tick?.cancel();
    final now = _now;
    final nextMinute = DateTime.utc(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    final sunset = widget.data.daily.first.sunset;
    final next =
        sunset != null && sunset.isAfter(now) && sunset.isBefore(nextMinute)
        ? sunset
        : nextMinute;
    _tick = Timer(next.difference(now), _refreshTime);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ForecastDashboard(:data, :demo, :quality, :onRefresh, :onDismiss) =
        widget;
    final now = _now;
    final local = data.cityTime(now);
    final current = data.current;
    final stamp = current?.timestamp ?? data.fetchedAt;
    final localStamp = stamp == null ? null : data.cityTime(stamp);
    final stale =
        current != null &&
        now.difference(current.timestamp) >= const Duration(hours: 1);

    final t = AppLocalizations.of(context)!;
    final day = data.daily.first;
    final settings = SettingsManager();
    final saved = settings.savedLocations.value.contains(data.city);
    final code = data.conditionCodeAt(now);
    final uvMax = data.uvMaxAt(now);
    final (icon, description) = weatherCondition(code, t);
    final timeLabel = data.offsetSeconds == null ? 'UTC' : t.localTime;
    final time = DateFormat.Hm(t.localeName);
    final date = DateFormat.MMMEd(t.localeName);
    final slots = data.next24Hours;
    final temperatures = slots.map((slot) => slot.temp);
    final low = slots.isEmpty ? day.minTemp : temperatures.reduce(math.min);
    final high = slots.isEmpty ? day.maxTemp : temperatures.reduce(math.max);
    final period = slots.isEmpty
        ? date.format(day.date)
        : '${slots.length * 3} h';
    final sameDay = DateUtils.isSameDay(day.date, local);
    final rangeDate = sameDay ? '' : ' · ${date.format(day.date)}';
    final locale = Localizations.localeOf(context).languageCode;
    final primary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SkyScene(
          weatherCode: code,
          localHour: local.hour,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 70),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white, fontSize: 15),
              child: IconTheme(
                data: const IconThemeData(color: Colors.white),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            data.city,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!demo) ...[
                          IconButton(
                            color: Colors.white,
                            tooltip: saved ? t.removeFavorite : t.addFavorite,
                            onPressed: () => saved
                                ? settings.removeLocation(data.city)
                                : settings.addLocation(data.city),
                            icon: Icon(
                              saved ? Icons.bookmark : Icons.bookmark_outline,
                            ),
                          ),
                          IconButton(
                            color: Colors.white,
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).refreshIndicatorSemanticLabel,
                            onPressed: onRefresh,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${date.format(local)} · ${time.format(local)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    Text(timeLabel, style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(
                      current == null
                          ? '${t.avgTemp}$rangeDate'
                          : stale
                          ? t.lastReading
                          : t.currentWeather,
                    ),
                    Text(
                      '${settings.convertTemp(current?.temp ?? day.temp).round()}${settings.tempUnit}',
                      style: const TextStyle(
                        fontSize: 64,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -3,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [Icon(icon, size: 20), Text(description)],
                    ),
                    Wrap(
                      spacing: 14,
                      runSpacing: 5,
                      children: [
                        Text(
                          '${t.feelsLike} ${_temp(current?.feelsLike ?? day.feelsLike)}',
                        ),
                        Semantics(
                          label:
                              '${t.forecastRange} $period, Min ${_temp(low)}, Max ${_temp(high)}',
                          excludeSemantics: true,
                          child: Text(
                            '$period  ·  ↓ ${_temp(low)}   ↑ ${_temp(high)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    if (localStamp != null)
                      Text(
                        '${t.updated} · ${DateUtils.isSameDay(localStamp, local) ? "" : "${date.format(localStamp)} · "}${time.format(localStamp)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceAround,
          spacing: 10,
          runSpacing: 12,
          children: [
            for (final (label, value, icon) in [
              (
                t.wind,
                '${t.number(settings.convertSpeed(current?.wind ?? day.wind))} ${settings.speedUnit}',
                Icons.air,
              ),
              (
                t.humidity,
                t.percent(current?.humidity ?? day.humidity),
                Icons.water_drop_outlined,
              ),
              (
                t.pressure,
                '${current?.pressure ?? day.pressure} hPa',
                Icons.speed,
              ),
            ])
              Column(
                spacing: 4,
                children: [
                  Icon(icon, color: Theme.of(context).colorScheme.primary),
                  Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(label),
                ],
              ),
          ],
        ),
        if (data.hourly.isNotEmpty)
          _HourlyStrip(hours: data.hourly, timeLabel: timeLabel),
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.dailyOutlook,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final d in data.daily)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(DateFormat.MMMEd(locale).format(d.date)),
                      ),
                      Icon(
                        weatherCondition(d.icon, t).$1,
                        semanticLabel: weatherCondition(d.icon, t).$2,
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '${_temp(d.minTemp)}   /   ${_temp(d.maxTemp)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (data.hourly.isNotEmpty)
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    AdvancedChartsScreen(weatherData: data, demo: demo),
              ),
            ),
            icon: const Icon(Icons.insights),
            label: Text(t.advancedAnalytics),
          ),
      ],
    );
    final secondary = DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xff102636)
            : const Color(0xff183c50),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.daily.length > 1) ForecastChart(dailyForecast: data.daily),
            if (data.hourly.isNotEmpty)
              HourlyPrecipitationGraph(next24Hours: slots),
            ClothingRecommendationCard(
              feelsLike: current?.feelsLike ?? day.feelsLike,
              weatherCode: code,
              isCurrent: current != null && !stale,
              wind: current?.wind ?? day.wind,
              humidity: current?.humidity ?? day.humidity,
            ),
            if (quality != null) AirQualityCard(airQuality: quality),
            if (uvMax != null) UVIndexCard(uvIndex: uvMax),
          ],
        ),
      ),
    );
    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (demo)
          Center(
            child: Chip(
              avatar: const Icon(Icons.science_outlined),
              label: Text(t.sample),
            ),
          ),
        for (final alert in data.alerts)
          AlertBanner(
            key: ObjectKey(alert),
            alert: alert,
            onDismiss: () => onDismiss(alert),
          ),
        LayoutBuilder(
          builder: (_, constraints) => constraints.maxWidth >= 850
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 22,
                  children: [
                    Expanded(child: primary),
                    Expanded(child: secondary),
                  ],
                )
              : Column(spacing: 20, children: [primary, secondary]),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  const _Panel({required this.child});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class _HourlyStrip extends StatelessWidget {
  final List<HourlyForecast> hours;
  final String timeLabel;
  const _HourlyStrip({required this.hours, required this.timeLabel});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Text(
            '${t.hourlyForecast} · $timeLabel',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final hour in hours)
                  SizedBox(
                    width: 74,
                    child: Column(
                      spacing: 8,
                      children: [
                        Text(DateFormat.Hm().format(hour.dateTime)),
                        Icon(
                          weatherCondition(hour.icon, t).$1,
                          semanticLabel: weatherCondition(hour.icon, t).$2,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        Text(
                          _temp(hour.temp),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(t.percent(hour.pop * 100)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
