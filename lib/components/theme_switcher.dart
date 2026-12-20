// lib/widgets/theme_switcher.dart
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

class ThemeSwitcher extends StatelessWidget {
  final VoidCallback onToggle;

  const ThemeSwitcher({super.key, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
      tooltip: AppLocalizations.of(context)!.toggleTheme,
      onPressed: onToggle,
    );
  }
}
