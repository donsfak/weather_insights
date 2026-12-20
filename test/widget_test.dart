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
    expect(find.text('Enter a city to discover the weather'), findsOneWidget);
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
  for (final width in [320.0, 1200.0]) {
    testWidgets('French preview at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      await SettingsManager().setLocale(const Locale('fr'));
      await tester.pumpWidget(const MyApp(initialThemeMode: ThemeMode.light));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorer la démo'));
      await tester.pumpAndSettle();
      expect(find.text('Abidjan'), findsOneWidget);
      expect(find.text('Données simulées'), findsOneWidget);
      final link = find.byIcon(Icons.insights);
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(TabBar), findsOneWidget);
      for (final index in [1, 2, 3]) {
        final tab = find.byType(Tab).at(index);
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
      }
    });
  }
}
