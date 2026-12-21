import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_insights_app/l10n/app_localizations.dart';
import 'package:weather_insights_app/managers/settings_manager.dart';
import 'package:weather_insights_app/widgets/clothing_recommendation_card.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    String code, {
    double feelsLike = 26,
    int humidity = 100,
    double wind = 2.57,
    bool fresh = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 250,
            child: ClothingRecommendationCard(
              feelsLike: feelsLike,
              humidity: humidity,
              wind: wind,
              weatherCode: code,
              isCurrent: fresh,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Abidjan, ciel couvert à 26 °C, de jour comme de nuit', (
    tester,
  ) async {
    for (final code in ['04d', '04n']) {
      await show(tester, code);
      expect(
        find.textContaining('Ciel couvert · Ressenti 26°C · Humidité 100'),
        findsOneWidget,
      );
      expect(find.text('Vêtements légers et respirants'), findsOneWidget);
      expect(find.text('Chapeau'), findsNothing);
      expect(find.text('Lunettes de soleil'), findsNothing);
      expect(find.text('Parapluie'), findsNothing);
    }
  });
  testWidgets(
    'Les accessoires suivent le passage du jour à la nuit et la fraîcheur du relevé',
    (tester) async {
      for (final code in ['01d', '02d']) {
        await show(tester, code, humidity: 45);
        expect(find.text('Chapeau'), findsOneWidget);
        expect(find.text('Lunettes de soleil'), findsOneWidget);
      }
      for (final code in ['01n', '02n', '03d', '50d']) {
        await show(tester, code);
        expect(find.text('Chapeau'), findsNothing);
        expect(find.text('Lunettes de soleil'), findsNothing);
      }
      await show(tester, '01d', fresh: false);
      expect(find.textContaining('Estimation'), findsOneWidget);
      expect(find.text('Chapeau'), findsNothing);
      expect(find.text('Lunettes de soleil'), findsNothing);
    },
  );
  testWidgets('Précipitations, vent et ressenti en unités impériales', (
    tester,
  ) async {
    SettingsManager().isCelsius.value = false;
    addTearDown(() => SettingsManager().isCelsius.value = true);
    await show(tester, '10n', feelsLike: 15, wind: 12);
    expect(find.textContaining('Ressenti 59°F'), findsOneWidget);
    for (final item in ['Manches longues', 'Parapluie', 'Coupe-vent']) {
      expect(find.text(item), findsOneWidget);
    }
    await show(tester, '11d');
    expect(find.text('Imperméable'), findsOneWidget);
    expect(find.text('Parapluie'), findsNothing);
    await show(tester, '13d', feelsLike: -2);
    expect(find.text('Bottes'), findsOneWidget);
    expect(find.text('Gants'), findsOneWidget);
  });
}
