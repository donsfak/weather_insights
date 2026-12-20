import 'dart:async';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../components/theme_switcher.dart';
import '../controllers/forecast_controller.dart';
import '../l10n/app_localizations.dart';
import '../managers/settings_manager.dart';
import '../models/demo_forecast.dart';
import '../services/air_quality_service.dart';
import '../services/connectivity_service.dart';
import '../services/notification_service.dart';
import '../services/weather_service.dart';
import '../services/widget_service.dart';
import '../widgets/preferences_drawer.dart';
import '../widgets/forecast_dashboard.dart';
import '../widgets/sky_scene.dart';
import 'map_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const HomeScreen({super.key, required this.onToggleTheme});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final forecast = ForecastController(WeatherService(), AirQualityService());
  final field = TextEditingController();
  final network = ConnectivityService();
  bool offline = false;
  @override
  void initState() {
    super.initState();
    network.connectionStatus.listen((connected) {
      if (!mounted) return;
      final retry =
          offline && connected && forecast.error == ForecastError.offline;
      setState(() => offline = !connected);
      if (retry) search(forecast.query);
    });
    network.initialize();
  }

  @override
  void dispose() {
    network.dispose();
    field.dispose();
    forecast.dispose();
    super.dispose();
  }

  Future<void> search(String city, {bool refresh = false}) async {
    FocusScope.of(context).unfocus();
    final result = await forecast.search(city, refresh: refresh && !offline);
    if (!mounted || result == null || result != forecast.weather) return;
    unawaited(WidgetService.updateWidget(result));
    if (SettingsManager().notificationsEnabled.value) {
      for (final alert in result.alerts) {
        unawaited(NotificationService.showWeatherAlert(alert));
      }
    }
  }

  void select(String city) {
    field.text = city;
    search(city);
  }

  void clear() {
    field.clear();
    forecast.reset();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final settings = SettingsManager();
    return ListenableBuilder(
      listenable: Listenable.merge([
        forecast,
        settings.isCelsius,
        settings.savedLocations,
      ]),
      builder: (context, _) {
        final data = forecast.weather;
        final message = switch (forecast.error) {
          ForecastError.empty => t.pleaseEnterCity,
          ForecastError.unknown => t.unknownCity,
          ForecastError.missingServer => t.missingServer,
          ForecastError.offline => t.noConnection,
          ForecastError.failed => t.error,
          null => null,
        };
        return Scaffold(
          drawer: PreferencesDrawer(select: select),
          appBar: AppBar(
            titleSpacing: 0,
            title: Text(
              t.weatherInsights,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            actions: [
              IconButton(
                tooltip: t.map,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MapScreen(
                      initialLocation: data == null
                          ? null
                          : LatLng(data.lat, data.lon),
                    ),
                  ),
                ),
                icon: const Icon(Icons.map_outlined),
              ),
              ThemeSwitcher(onToggle: widget.onToggleTheme),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                if (forecast.query.isNotEmpty) {
                  await search(forecast.query, refresh: true);
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        ValueListenableBuilder(
                          valueListenable: field,
                          builder: (_, value, child) => TextField(
                            controller: field,
                            textInputAction: TextInputAction.search,
                            onSubmitted: search,
                            decoration: InputDecoration(
                              hintText: t.searchCity,
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (value.text.isNotEmpty || data != null)
                                    IconButton(
                                      tooltip: MaterialLocalizations.of(
                                        context,
                                      ).clearButtonTooltip,
                                      onPressed: clear,
                                      icon: const Icon(Icons.clear),
                                    ),
                                  IconButton.filled(
                                    tooltip: t.searchCity,
                                    onPressed: () => search(field.text),
                                    icon: Icon(
                                      Icons.arrow_forward,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (forecast.service.preview && !forecast.demo)
                          Text(
                            'Open-Meteo · GeoNames · CC BY 4.0',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        if (offline) Text(t.noConnection),
                        if (forecast.loading) const LinearProgressIndicator(),
                        if (message != null)
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                message,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                              if (forecast.query.isNotEmpty &&
                                  forecast.error != ForecastError.missingServer)
                                TextButton(
                                  onPressed: () => search(field.text),
                                  child: Text(t.tryAgain),
                                ),
                            ],
                          ),
                        if (data == null && !forecast.loading) ...[
                          SkyScene(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                40,
                                24,
                                112,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: .74,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 14,
                                    children: [
                                      Text(
                                        t.slogan,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 34,
                                          height: 1.08,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: -1,
                                        ),
                                      ),
                                      Text(
                                        t.enterCity,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                        ),
                                      ),
                                      FilledButton.tonalIcon(
                                        onPressed: () {
                                          field.clear();
                                          forecast.reset(
                                            demoForecast(
                                              DateTime.now().toUtc(),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                        ),
                                        label: Text(t.demo),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (settings.savedLocations.value.isNotEmpty)
                            Text(t.savedLocations),
                          Wrap(
                            spacing: 10,
                            children: [
                              for (final city in settings.savedLocations.value)
                                ActionChip(
                                  avatar: const Icon(Icons.place_outlined),
                                  label: Text(city),
                                  onPressed: () => select(city),
                                ),
                            ],
                          ),
                        ],
                        if (data != null)
                          ForecastDashboard(
                            data: data,
                            quality: forecast.quality,
                            demo: forecast.demo,
                            onDismiss: (alert) =>
                                setState(() => data.alerts.remove(alert)),
                            onRefresh: () =>
                                search(forecast.query, refresh: true),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
