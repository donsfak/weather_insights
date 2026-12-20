import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_insights_app/managers/settings_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final settings = SettingsManager();
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      late bool allowed;
      late int requests;
      setUp(() async {
        debugDefaultTargetPlatformOverride = platform;
        if (platform == TargetPlatform.iOS) {
          IOSFlutterLocalNotificationsPlugin.registerWith();
        } else {
          AndroidFlutterLocalNotificationsPlugin.registerWith();
        }
        allowed = false;
        requests = 0;
        messenger.setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'requestPermissions':
            case 'requestNotificationsPermission':
              requests++;
              return allowed;
            case 'checkPermissions':
              return {'isEnabled': allowed, 'isAlertEnabled': allowed};
            case 'areNotificationsEnabled':
              return allowed;
            default:
              throw UnsupportedError(call.method);
          }
        });
        SharedPreferences.setMockInitialValues({});
        await settings.init();
      });
      tearDown(() {
        messenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      });
      test('Fresh install and denied permission stay off', () async {
        expect(settings.notificationsEnabled.value, isFalse);
        expect(requests, 0);
        expect(await settings.setNotifications(true), isFalse);
        expect(requests, 1);
        expect(settings.notificationsEnabled.value, isFalse);
        expect(
          (await SharedPreferences.getInstance()).getBool(
            'notificationsEnabled',
          ),
          isFalse,
        );
      });
      test('Grant, restart, revoke and restore without prompting', () async {
        allowed = true;
        expect(await settings.setNotifications(true), isTrue);
        expect(settings.notificationsEnabled.value, isTrue);
        allowed = false;
        await settings.init();
        expect(settings.notificationsEnabled.value, isFalse);
        allowed = true;
        await settings.syncNotifications();
        expect(settings.notificationsEnabled.value, isTrue);
        await settings.setNotifications(false);
        await settings.syncNotifications();
        expect(settings.notificationsEnabled.value, isFalse);
        expect(requests, 1);
      });
    });
  }
}
