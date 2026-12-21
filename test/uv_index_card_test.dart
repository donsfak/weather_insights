import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_insights_app/l10n/app_localizations.dart';
import 'package:weather_insights_app/widgets/uv_index_card.dart';

void main() {
  for (final (raw, value, label, color, advice) in [
    (2.94, '2,9', 'Faible', 0xFF00E400, 'Pas de protection nécessaire'),
    (2.95, '3,0', 'Modéré', 0xFFF7E400, 'Crème solaire SPF 30+'),
    (5.94, '5,9', 'Modéré', 0xFFF7E400, 'Crème solaire SPF 30+'),
    (5.95, '6,0', 'Élevé', 0xFFF85900, 'SPF 30+, chapeau, lunettes'),
    (
      7.95,
      '8,0',
      'Très élevé',
      0xFFD8001D,
      'Protection supplémentaire requise',
    ),
    (10.95, '11,0', 'Extrême', 0xFF6B49C8, 'Éviter le soleil 10h-16h'),
  ]) {
    testWidgets('UV $raw affiche $value avec le niveau $label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: UVIndexCard(uvIndex: raw)),
        ),
      );
      await tester.pumpAndSettle();
      for (final text in [value, label]) {
        expect(tester.widget<Text>(find.text(text)).style?.color, Color(color));
      }
      expect(find.text(advice), findsOneWidget);
    });
  }
}
