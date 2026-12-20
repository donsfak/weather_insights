import 'package:intl/intl.dart';
import '../l10n/weather_format.dart';
import '../l10n/app_localizations.dart';
import 'package:home_widget/home_widget.dart';
import '../models/weather_model.dart';
import '../managers/settings_manager.dart';

import 'package:flutter/foundation.dart';
import 'dart:io';

class WidgetService {
  static const String _widgetName = 'WeatherWidget';

  /// Update widget with current weather data
  static Future<void> updateWidget(WeatherModel? weather) async {
    if (kIsWeb) return;
    // Only Android has a native widget target in this project.
    if (!Platform.isAndroid) return;

    if (weather == null) {
      debugPrint('[WidgetService] No weather data to update widget');
      return;
    }

    try {
      final t = lookupAppLocalizations(SettingsManager().locale.value);
      final currentDay = weather.daily.first;
      final current = weather.current;
      final temp = SettingsManager().convertTemp(
        current?.temp ?? currentDay.temp,
      );
      final tempUnit = SettingsManager().tempUnit;

      // Save data to shared preferences for widget
      await HomeWidget.saveWidgetData<String>('city', weather.city);
      await HomeWidget.saveWidgetData<String>(
        'temperature',
        '${temp.toStringAsFixed(0)}$tempUnit',
      );
      await HomeWidget.saveWidgetData<String>(
        'condition',
        t.condition(current?.icon ?? currentDay.icon),
      );
      await HomeWidget.saveWidgetData<String>(
        'feelsLike',
        '${SettingsManager().convertTemp(current?.feelsLike ?? currentDay.feelsLike).toStringAsFixed(0)}$tempUnit',
      );
      await HomeWidget.saveWidgetData<int>(
        'humidity',
        current?.humidity ?? currentDay.humidity,
      );
      await HomeWidget.saveWidgetData<String>(
        'wind',
        '${t.number(SettingsManager().convertSpeed(current?.wind ?? currentDay.wind))} ${SettingsManager().speedUnit}',
      );

      // Save 3-day forecast for medium widget
      for (int i = 0; i < 3 && i < weather.daily.length; i++) {
        final day = weather.daily[i];
        final dayTemp = SettingsManager().convertTemp(day.temp);
        await HomeWidget.saveWidgetData<String>(
          'day${i}_temp',
          '${dayTemp.toStringAsFixed(0)}$tempUnit',
        );
        await HomeWidget.saveWidgetData<String>(
          'day${i}_condition',
          t.condition(day.icon),
        );
        await HomeWidget.saveWidgetData<String>(
          'day${i}_date',
          DateFormat.E(t.localeName).format(day.date),
        );
      }

      // Save last update time
      await HomeWidget.saveWidgetData<String>(
        'lastUpdate',
        _formatTime(DateTime.now()),
      );

      // Update the widget
      await HomeWidget.updateWidget(
        name: _widgetName,
        androidName: _widgetName,
      );

      debugPrint('[WidgetService] Widget updated successfully');
    } catch (e) {
      debugPrint('[WidgetService] Error updating widget: $e');
    }
  }

  /// Format time for display
  static String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Get weather icon based on condition
  static String getWeatherIcon(String condition) {
    final lower = condition.toLowerCase();
    if (lower.contains('clear') || lower.contains('sunny')) return '☀️';
    if (lower.contains('cloud')) return '☁️';
    if (lower.contains('rain') || lower.contains('drizzle')) return '🌧️';
    if (lower.contains('thunder') || lower.contains('storm')) return '⛈️';
    if (lower.contains('snow')) return '❄️';
    if (lower.contains('mist') || lower.contains('fog')) return '🌫️';
    if (lower.contains('wind')) return '💨';
    return '🌤️';
  }
}
