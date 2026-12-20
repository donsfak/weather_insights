import '../l10n/weather_format.dart';
import 'package:flutter/material.dart';
import '../models/air_quality_model.dart';
import 'dart:ui';
import '../l10n/app_localizations.dart';

class AirQualityCard extends StatelessWidget {
  final AirQualityModel? airQuality;

  const AirQualityCard({super.key, required this.airQuality});

  @override
  Widget build(BuildContext context) {
    if (airQuality == null) {
      return const SizedBox.shrink();
    }

    final aqiColor = _getAQIColor(airQuality!.aqi);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.air, color: aqiColor, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.airQuality,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: aqiColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: aqiColor, width: 2),
                    ),
                    child: Text(
                      _getAQILevel(context, airQuality!.aqi),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: aqiColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _getHealthRecommendation(context, airQuality!.aqi),
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildPollutant(
                    'PM2.5',
                    AppLocalizations.of(context)!.number(airQuality!.pm2_5),
                    'μg/m³',
                  ),
                  _buildPollutant(
                    'PM10',
                    AppLocalizations.of(context)!.number(airQuality!.pm10),
                    'μg/m³',
                  ),
                  _buildPollutant(
                    'O₃',
                    AppLocalizations.of(context)!.number(airQuality!.o3),
                    'μg/m³',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPollutant(String name, String value, String unit) {
    return Column(
      children: [
        Text(name, style: const TextStyle(fontSize: 12, color: Colors.white)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(unit, style: TextStyle(fontSize: 13, color: Colors.white)),
      ],
    );
  }

  Color _getAQIColor(int aqi) {
    switch (aqi) {
      case 1:
        return const Color(0xFF00E400); // Good - Green
      case 2:
        return const Color(0xFFF7E400); // Fair - Yellow
      case 3:
        return const Color(0xFFF85900); // Moderate - Orange
      case 4:
        return const Color(0xFFD8001D); // Poor - Red
      case 5:
        return const Color(0xFF6B49C8); // Very Poor - Purple
      default:
        return Colors.grey;
    }
  }

  String _getAQILevel(BuildContext context, int aqi) {
    switch (aqi) {
      case 1:
        return AppLocalizations.of(context)!.aqiGood;
      case 2:
        return AppLocalizations.of(context)!.aqiFair;
      case 3:
        return AppLocalizations.of(context)!.aqiModerate;
      case 4:
        return AppLocalizations.of(context)!.aqiPoor;
      case 5:
        return AppLocalizations.of(context)!.aqiVeryPoor;
      default:
        return AppLocalizations.of(context)!.unknown;
    }
  }

  String _getHealthRecommendation(BuildContext context, int aqi) {
    switch (aqi) {
      case 1:
        return AppLocalizations.of(context)!.aqiRecGood;
      case 2:
        return AppLocalizations.of(context)!.aqiRecFair;
      case 3:
        return AppLocalizations.of(context)!.aqiRecModerate;
      case 4:
        return AppLocalizations.of(context)!.aqiRecPoor;
      case 5:
        return AppLocalizations.of(context)!.aqiRecVeryPoor;
      default:
        return AppLocalizations.of(context)!.noDataAvailable;
    }
  }
}
