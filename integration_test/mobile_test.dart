import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:weather_insights_app/main.dart' as app;
import 'package:weather_insights_app/l10n/app_localizations.dart';
import 'package:weather_insights_app/widgets/forecast_dashboard.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Native startup, demo, charts and clear', (tester) async {
    await app.main();
    await tester.pumpAndSettle();
    final t = AppLocalizations.of(tester.element(find.byType(TextField)))!;
    final button = find.text(t.demo);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(t.sample), findsOneWidget);
    expect(find.byType(ForecastDashboard), findsOneWidget);
    final charts = find.byIcon(Icons.insights);
    await tester.ensureVisible(charts);
    await tester.pumpAndSettle();
    await tester.tap(charts);
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final clear = find.byIcon(Icons.clear);
    await tester.ensureVisible(clear);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(button, findsOneWidget);
  });
}
