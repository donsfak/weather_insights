import 'package:flutter/material.dart';
import '../managers/settings_manager.dart';
import '../l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';

class PreferencesDrawer extends StatelessWidget {
  final ValueChanged<String> select;
  const PreferencesDrawer({super.key, required this.select});
  @override
  Widget build(BuildContext context) {
    final settings = SettingsManager();
    final t = AppLocalizations.of(context)!;
    return Drawer(
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            settings.savedLocations,
            settings.isCelsius,
            settings.notificationsEnabled,
            settings.notificationPending,
          ]),
          builder: (_, child) => ListView(
            padding: const EdgeInsets.all(12),
            children: [
              ListTile(
                title: Text(
                  t.settings,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                trailing: const CloseButton(),
              ),
              SwitchListTile(
                title: Text(t.temperatureUnit),
                subtitle: Text(settings.tempUnit),
                value: settings.isCelsius.value,
                onChanged: (_) => settings.toggleUnit(),
              ),
              ListTile(
                title: Text(t.language),
                trailing: DropdownButton<String>(
                  value: settings.locale.value.languageCode,
                  items: [
                    DropdownMenuItem(value: 'en', child: Text(t.english)),
                    DropdownMenuItem(value: 'fr', child: Text(t.french)),
                  ],
                  onChanged: (v) {
                    if (v != null) settings.setLocale(Locale(v));
                  },
                ),
              ),
              if (!kIsWeb &&
                  (defaultTargetPlatform == TargetPlatform.android ||
                      defaultTargetPlatform == TargetPlatform.iOS))
                SwitchListTile(
                  title: Text(t.notifications),
                  value: settings.notificationsEnabled.value,
                  onChanged: settings.notificationPending.value
                      ? null
                      : (v) async {
                          final success = await settings.setNotifications(v);
                          if (!success && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.notificationDenied)),
                            );
                            Navigator.pop(context);
                          }
                        },
                ),
              const Divider(height: 40),
              ListTile(
                title: Text(t.savedLocations),
                subtitle: settings.savedLocations.value.isEmpty
                    ? Text(t.noSavedLocations)
                    : null,
              ),
              for (final city in settings.savedLocations.value)
                ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(city),
                  onTap: () {
                    Navigator.pop(context);
                    select(city);
                  },
                  trailing: IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).deleteButtonTooltip,
                    onPressed: () => settings.removeLocation(city),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
