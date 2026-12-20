import '../managers/settings_manager.dart';
import '../l10n/weather_format.dart';
import '../l10n/app_localizations.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import '../models/weather_model.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Initialize notification service
  static Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint('[NotificationService] Tapped: ${details.payload}');
      },
    );

    _initialized = true;
    debugPrint('[NotificationService] Initialized');
  }

  static Future<bool> hasPermission({bool request = false}) async {
    try {
      final ios = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        if (request &&
            await ios.requestPermissions(
                  alert: true,
                  badge: true,
                  sound: true,
                ) !=
                true) {
          return false;
        }
        final status = await ios.checkPermissions();
        return status != null && status.isEnabled && status.isAlertEnabled;
      }
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return false;
      if (request && await android.requestNotificationsPermission() != true) {
        return false;
      }
      return await android.areNotificationsEnabled() == true;
    } catch (error) {
      debugPrint('Notification permission unavailable: ${error.runtimeType}');
      return false;
    }
  }

  /// Show weather alert notification
  static Future<void> showWeatherAlert(WeatherAlert alert) async {
    final t = lookupAppLocalizations(SettingsManager().locale.value);
    final androidDetails = AndroidNotificationDetails(
      'weather_alerts',
      t.alertTitle,
      channelDescription: t.alertDesc,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      alert.hashCode,
      '⚠️ ${alert.event}',
      alert.description.length > 100
          ? '${alert.description.substring(0, 100)}...'
          : alert.description,
      details,
      payload: 'alert:${alert.event}',
    );

    debugPrint('[NotificationService] Showed alert: ${alert.event}');
  }

  /// Show daily weather summary
  static Future<void> showDailySummary(WeatherModel weather) async {
    final today = weather.daily.first;
    final temp = today.temp.toStringAsFixed(0);

    final t = lookupAppLocalizations(SettingsManager().locale.value);
    final androidDetails = AndroidNotificationDetails(
      'daily_weather',
      t.dailySummary,
      channelDescription: t.dailySummary,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    final details = NotificationDetails(android: androidDetails);

    await _notifications.show(
      0,
      '🌤️ ${t.dailySummary} · ${weather.city}',
      '$temp°C · ${t.condition(today.icon)}',
      details,
      payload: 'daily_summary',
    );

    debugPrint('[NotificationService] Showed daily summary');
  }

  /// Cancel all notifications
  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
    debugPrint('[NotificationService] Cancelled all notifications');
  }
}
