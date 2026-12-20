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

(IconData, String) _condition(String code, AppLocalizations t) =>
    switch (code.replaceAll(RegExp(r'[dn]$'), '')) {
      '01' => (
        code.endsWith('n') ? Icons.nightlight_round : Icons.wb_sunny_outlined,
        t.clearSky,
      ),
      '02' || '03' || '04' => (Icons.cloud_outlined, t.cloudy),
      '09' || '10' => (Icons.water_drop_outlined, t.rainy),
      '11' => (Icons.thunderstorm_outlined, t.stormy),
      '13' => (Icons.ac_unit, t.snowy),
      '50' => (Icons.foggy, t.foggy),
      _ => (Icons.cloud_queue, t.noDataAvailable),
    };

class ForecastDashboard extends StatelessWidget {
  final WeatherModel data;
  final AirQualityModel? quality;
  final bool demo;
  final ValueChanged<WeatherAlert> onDismiss;
  final VoidCallback onRefresh;
  const ForecastDashboard({
    super.key,
    required this.data,
    required this.quality,
    required this.demo,
    required this.onDismiss,
    required this.onRefresh,
  });
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final day = data.daily.first;
    final settings = SettingsManager();
    final saved = settings.savedLocations.value.contains(data.city);
    final (icon, description) = _condition(day.icon, t);
    final locale = Localizations.localeOf(context).languageCode;
    final primary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SkyScene(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 16, 90),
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
                            tooltip: t.savedLocations,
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
                    Text(DateFormat.MMMEd(locale).format(day.date)),
                    Text(t.avgTemp),
                    Text(
                      '${settings.convertTemp(day.temp).round()}${settings.tempUnit}',
                      style: const TextStyle(
                        fontSize: 60,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -3,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [Icon(icon, size: 20), Text(description)],
                    ),
                    Text('${t.feelsLike} ${_temp(day.feelsLike)}'),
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
                '${settings.convertSpeed(day.wind).toStringAsFixed(1)} ${settings.speedUnit}',
                Icons.air,
              ),
              (t.humidity, '${day.humidity}%', Icons.water_drop_outlined),
              (t.pressure, '${day.pressure} hPa', Icons.speed),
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
        if (data.hourly.isNotEmpty) _HourlyStrip(hours: data.hourly),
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
                        _condition(d.icon, t).$1,
                        semanticLabel: _condition(d.icon, t).$2,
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
              HourlyPrecipitationGraph(hourlyData: data.hourly),
            ClothingRecommendationCard(
              temperature: day.temp,
              condition: day.condition,
              wind: day.wind,
              humidity: day.humidity,
            ),
            if (quality != null) AirQualityCard(airQuality: quality),
            if (day.uvi > 0) UVIndexCard(uvIndex: day.uvi),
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
  const _HourlyStrip({required this.hours});
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Text(
            '${t.hourlyForecast} · UTC',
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
                          _condition(hour.icon, t).$1,
                          semanticLabel: _condition(hour.icon, t).$2,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        Text(
                          _temp(hour.temp),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('${(hour.pop * 100).round()}%'),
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
