import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:weather_insights_app/services/open_meteo_preview.dart';

/// Optional live smoke test, separate from the deterministic test suite.
Future<void> main() async {
  final client = http.Client();
  try {
    final result = await OpenMeteoPreview(client).search('Abidjan');
    if (result == null ||
        result.city != 'Abidjan' ||
        result.hourly.isEmpty ||
        result.daily.isEmpty) {
      throw StateError('Abidjan forecast missing');
    }
    stdout.writeln(
      '${result.city} · ${result.hourly.length} slots · ${result.daily.length} days',
    );
  } finally {
    client.close();
  }
}
