import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/weather_format.dart';
import '../managers/settings_manager.dart';
import 'glass_container.dart';

class ClothingRecommendationCard extends StatelessWidget {
  /// Decisions always use Celsius and m/s, independent of the display units.
  final double feelsLike;
  final String weatherCode;
  final double wind;
  final int humidity;
  final bool isCurrent;

  const ClothingRecommendationCard({
    super.key,
    required this.feelsLike,
    required this.weatherCode,
    required this.wind,
    required this.humidity,
    required this.isCurrent,
  });

  List<(String, String)> _recommendations(AppLocalizations t) {
    final sunny = isCurrent && (weatherCode == '01d' || weatherCode == '02d');
    final condition = weatherCode.replaceFirst(RegExp(r'[dn]$'), '');
    return [
      if (feelsLike < 0) ...[
        ('🧥', t.heavyCoat),
        ('🧤', t.gloves),
        ('🧣', t.scarf),
      ] else if (feelsLike < 10) ...[
        ('🧥', t.jacket),
        ('🧣', t.scarf),
      ] else if (feelsLike < 20)
        ('👕', t.longSleeves)
      else if (humidity >= 75)
        ('👕', t.breathableClothes)
      else if (feelsLike < 25)
        ('👕', t.lightClothes)
      else
        ('👕', t.tShirt),
      if (sunny && feelsLike >= 25) ('🧢', t.hat),
      if (sunny) ('🕶️', t.sunglasses),
      if (condition == '09' || condition == '10') ('☂️', t.umbrella),
      if (condition == '11') ('🧥', t.raincoat),
      if (condition == '13') ('👢', t.boots),
      if (wind > 10 && condition != '11') ('🧥', t.windbreaker),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final units = SettingsManager();
    final summary = [
      if (!isCurrent) t.estimatedOutfit,
      t.condition(weatherCode),
      '${t.feelsLike} ${units.convertTemp(feelsLike).round()}${units.tempUnit}',
      '${t.humidity} ${t.percent(humidity)}',
    ];
    return GlassContainer(
      opacity: .08,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            children: [
              const Icon(Icons.checkroom, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t.whatToWear,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          Text(
            summary.join(' · '),
            style: const TextStyle(
              color: Color(0xffd8eef5),
              fontSize: 14,
              height: 1.4,
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (icon, label) in _recommendations(t))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Text(icon, style: const TextStyle(fontSize: 20)),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
