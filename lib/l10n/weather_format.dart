import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'app_localizations.dart';

extension WeatherFormat on AppLocalizations {
  String number(num value, [int precision = 1]) => NumberFormat(
    precision == 0 ? '0' : '0.${'0' * precision}',
    localeName,
  ).format(value);
  String percent(num value) =>
      NumberFormat.percentPattern(localeName).format(value / 100);
  String condition(String code) => weatherCondition(code, this).$2;
}

(IconData, String) weatherCondition(String code, AppLocalizations t) =>
    switch (code.replaceAll(RegExp(r'[dn]$'), '')) {
      '01' => (
        code.endsWith('n') ? Icons.nightlight_round : Icons.wb_sunny_outlined,
        t.clearSky,
      ),
      '02' => (Icons.cloud_outlined, t.partlyCloudy),
      '03' => (Icons.cloud_outlined, t.cloudy),
      '04' => (Icons.cloud_outlined, t.overcastClouds),
      '09' || '10' => (Icons.water_drop_outlined, t.rainy),
      '11' => (Icons.thunderstorm_outlined, t.stormy),
      '13' => (Icons.ac_unit, t.snowy),
      '50' => (Icons.foggy, t.foggy),
      _ => (Icons.cloud_queue, t.noDataAvailable),
    };
