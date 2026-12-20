import 'package:weather_insights_app/models/weather_model.dart';
import 'package:weather_insights_app/widgets/forecast_dashboard.dart';
import 'dart:convert';
import 'dart:io';
import 'package:weather_insights_app/l10n/app_localizations.dart';
import 'package:weather_insights_app/l10n/weather_format.dart';
import 'package:weather_insights_app/models/demo_forecast.dart';
import 'package:weather_insights_app/screens/weather_details_screen.dart';
import 'package:weather_insights_app/services/precipitation_service.dart';
import 'package:weather_insights_app/widgets/map_timeline_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_insights_app/main.dart';
import 'package:weather_insights_app/managers/settings_manager.dart';
import 'package:weather_insights_app/components/theme_switcher.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsManager().init();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in ['connectivity', 'connectivity_status']) {
      messenger.setMockMethodCallHandler(
        MethodChannel('dev.fluttercommunity.plus/$name'),
        (call) async => ['wifi'],
      );
    }
  });

  testWidgets('Search, clear and change theme', (tester) async {
    await tester.pumpWidget(const MyApp(initialThemeMode: ThemeMode.light));
    await tester.pumpAndSettle();
    expect(
      find.text('Entrez une ville pour découvrir la météo'),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.enterText(find.byType(TextField), 'Abidjan');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(find.text('Abidjan'), findsNothing);
    await tester.tap(find.byType(ThemeSwitcher));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ThemeSwitcher))).brightness,
      Brightness.dark,
    );
  });
  test('French catalogue covers every English label', () {
    Map<String, dynamic> labels(String locale) =>
        (jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
              as Map<String, dynamic>)
          ..removeWhere((key, _) => key.startsWith('@'));
    final french = labels('fr');
    expect(french.keys, unorderedEquals(labels('en').keys));
    expect(french.values, everyElement(isNotEmpty));
  });

  testWidgets('French settings on English device and saved language choice', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await tester.pumpWidget(const MyApp(initialThemeMode: ThemeMode.light));
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    for (final label in [
      'Paramètres',
      'Unité de température',
      'Langue',
      'Français',
      'Notifications',
      'Lieux enregistrés',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anglais').last);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await SettingsManager().init();
    expect(SettingsManager().locale.value, const Locale('en'));
  });

  Widget localized(Widget child) => MaterialApp(
    locale: const Locale('fr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  testWidgets('Radar uses actual UTC frame times and French dates', (
    tester,
  ) async {
    await tester.pumpWidget(
      localized(
        Scaffold(
          body: MapTimelineControl(
            frames: [
              for (final minute in [5, 15])
                PrecipitationFrame(
                  timestamp:
                      DateTime.utc(
                        2026,
                        2,
                        1,
                        10,
                        minute,
                      ).millisecondsSinceEpoch ~/
                      1000,
                  path: '/$minute',
                ),
            ],
            index: 1,
            isPlaying: false,
            onChanged: (_) {},
            onPlayPause: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('10:15 UTC'), findsOneWidget);
    expect(find.textContaining('févr'), findsOneWidget);
    expect(find.byTooltip('Lire l’animation'), findsOneWidget);
  });

  testWidgets('French details, decimal separator and weather conditions', (
    tester,
  ) async {
    final data = demoForecast(DateTime.utc(2026, 2, 1));
    await tester.pumpWidget(
      localized(
        WeatherDetailsScreen(day: data.daily.first, hourlyData: data.hourly),
      ),
    );
    await tester.pump();
    final t = AppLocalizations.of(
      tester.element(find.byType(WeatherDetailsScreen)),
    )!;
    expect(t.number(12.5), '12,5');
    expect(t.condition('10n'), 'Pluie');
    for (final label in ['Aperçu', 'Par heure', 'Tendance']) {
      expect(find.text(label), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  });

  test('The forecast range covers eight slots across midnight', () {
    final data = demoForecast(DateTime.utc(2026, 12, 31, 21));
    expect(data.daily.first.minTemp, data.daily.first.maxTemp);
    expect(data.next24Hours.length, 8);
    expect(data.next24Hours.last.dateTime, DateTime.utc(2027, 1, 1, 18));
    expect(data.next24Hours.map((e) => e.temp), containsAll([23, 31]));
  });

  test('City midnight splits forecast ranges and survives cache reload', () {
    final fixture = jsonDecode(
      File('test/fixtures/weather_response.json').readAsStringSync(),
    );
    final entry = fixture['list'].first;
    fixture['city']['timezone'] = 19800;
    fixture['list'] = [
      for (final h in [18, 21])
        {
          ...entry,
          'dt': DateTime.utc(2026, 12, 31, h).millisecondsSinceEpoch ~/ 1000,
          'main': {...entry['main'], 'temp': h},
        },
    ];
    final data = WeatherModel.fromCacheJson(
      WeatherModel.fromJson(fixture).toJson(),
    );
    expect(data.hourly.first.dateTime, DateTime.utc(2026, 12, 31, 23, 30));
    expect(data.hourly.last.dateTime, DateTime.utc(2027, 1, 1, 2, 30));
    expect(data.daily.length, 2);
    expect(data.daily.first.maxTemp, 18);
    expect(data.daily.last.minTemp, 21);
    expect(data.daily.last.date, DateTime.utc(2027, 1, 1));
  });

  testWidgets(
    'A stale reading or missing observation is never marked current',
    (tester) async {
      final data = demoForecast(
        DateTime.now().toUtc().subtract(const Duration(hours: 2)),
      );
      Future<void> show(WeatherModel weather) async {
        await tester.pumpWidget(
          localized(
            Scaffold(
              body: SingleChildScrollView(
                child: ForecastDashboard(
                  data: weather,
                  quality: null,
                  demo: false,
                  onDismiss: (_) {},
                  onRefresh: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Actuellement'), findsNothing);
      }

      await show(data);
      expect(find.text('Dernier relevé'), findsOneWidget);
      await show(WeatherModel.fromCacheJson(data.toJson()..remove('current')));
      expect(find.textContaining('Température moyenne'), findsWidgets);
      expect(find.textContaining('Mise à jour'), findsOneWidget);
    },
  );

  for (final width in [320.0, 1200.0]) {
    testWidgets('French preview at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      expect(SettingsManager().locale.value, const Locale('fr'));
      await tester.pumpWidget(const MyApp(initialThemeMode: ThemeMode.light));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorer la démo'));
      await tester.pumpAndSettle();
      expect(find.text('Abidjan'), findsOneWidget);
      expect(find.text('Données simulées'), findsOneWidget);
      expect(find.text('Actuellement'), findsOneWidget);
      expect(find.textContaining('24 h  ·  ↓'), findsOneWidget);
      expect(find.text('Heure locale'), findsOneWidget);
      expect(find.textContaining('Mise à jour'), findsOneWidget);
      final values = find.text('Afficher les valeurs').first;
      await tester.ensureVisible(values);
      await tester.pumpAndSettle();
      await tester.tap(values);
      await tester.pumpAndSettle();
      expect(find.textContaining('°   Max'), findsWidgets);
      final link = find.byIcon(Icons.insights);
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.textContaining('Température moyenne'), findsWidgets);
      for (final title in [
        'Prévisions par tranche de 3 h',
        'Radar',
        'Jour et nuit',
        'Carte thermique',
      ]) {
        expect(find.text(title), findsWidgets);
      }
      for (final index in [1, 2, 3]) {
        final tab = find.byType(Tab).at(index);
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(
          find.text(
            ['', 'Profil météo', 'Jour et nuit', 'Température · °C'][index],
          ),
          findsWidgets,
        );
      }
    });
  }
}
