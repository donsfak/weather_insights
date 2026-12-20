// ignore_for_file: deprecated_member_use

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'models/cache_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'managers/settings_manager.dart';
import 'services/cache_service.dart';
import 'services/notification_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize notification service
  await NotificationService.initialize();

  await Hive.initFlutter();
  Hive.registerAdapter(CachedWeatherAdapter());
  Hive.registerAdapter(CachedAirQualityAdapter());

  try {
    await CacheService.prune();
  } catch (error) {
    debugPrint('Cache maintenance failed: ${error.runtimeType}');
  }
  await SettingsManager().init();

  final prefs = await SharedPreferences.getInstance();
  final savedTheme = prefs.getString('themeMode') ?? 'system';
  final initialThemeMode = savedTheme == 'dark'
      ? ThemeMode.dark
      : savedTheme == 'light'
      ? ThemeMode.light
      : ThemeMode.system;

  runApp(MyApp(initialThemeMode: initialThemeMode));
}

class MyApp extends StatefulWidget {
  final ThemeMode initialThemeMode;
  const MyApp({super.key, required this.initialThemeMode});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ThemeMode _themeMode;
  late final AppLifecycleListener _lifecycle;

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
    _lifecycle = AppLifecycleListener(
      onResume: SettingsManager().syncNotifications,
    );
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      if (_themeMode == ThemeMode.light ||
          (_themeMode == ThemeMode.system &&
              MediaQuery.platformBrightnessOf(context) == Brightness.light)) {
        _themeMode = ThemeMode.dark;
        prefs.setString('themeMode', 'dark');
      } else {
        _themeMode = ThemeMode.light;
        prefs.setString('themeMode', 'light');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: SettingsManager().locale,
      builder: (context, locale, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Weather Insights',
          themeMode: _themeMode,
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr'), Locale('en')],
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          home: HomeScreen(onToggleTheme: _toggleTheme),
        );
      },
    );
  }
}

ThemeData appTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xff12656c),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: brightness == Brightness.light
        ? const Color(0xfff2f6f6)
        : const Color(0xff0c1923),
    appBarTheme: AppBarTheme(
      systemOverlayStyle: brightness == Brightness.light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}
