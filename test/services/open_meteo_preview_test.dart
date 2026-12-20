import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_insights_app/services/open_meteo_preview.dart';

void main() {
  test('An unknown city stops after geocoding', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'geocoding-api.open-meteo.com');
      return http.Response('{}', 200);
    });
    addTearDown(client.close);
    expect(await OpenMeteoPreview(client).search('Unknown'), isNull);
  });
  test(
    'Keyless forecast groups precipitation and preserves UTC and units',
    () async {
      final client = MockClient((request) async {
        if (request.url.host == 'geocoding-api.open-meteo.com') {
          return http.Response(
            '{"results":[{"name":"Abidjan","latitude":5.35,"longitude":-4.0}]}',
            200,
          );
        }
        expect(request.url.queryParameters['wind_speed_unit'], 'ms');
        expect(request.url.queryParameters['timezone'], 'GMT');
        return http.Response(
          jsonEncode({
            'hourly': {
              'time': [
                '2026-01-01T21:00',
                '2026-01-01T22:00',
                '2026-01-01T23:00',
                '2026-01-02T00:00',
              ],
              'weather_code': [61, 61, 61, 0],
              'is_day': [0, 0, 0, 0],
              'precipitation': [1, 2, 0, 0],
              'precipitation_probability': [30, 50, 10, 0],
              'pressure_msl': [1012, 1013, 1014, 1015],
              'temperature_2m': [27, 26, 25, 24],
              'apparent_temperature': [28, 27, 26, 25],
              'wind_speed_10m': [4, 4, 4, 4],
              'wind_direction_10m': [90, 90, 90, 90],
              'visibility': [10000, 10000, 10000, 10000],
              'cloud_cover': [66, 66, 55, 10],
              'relative_humidity_2m': [80, 80, 80, 70],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);
      final weather = (await OpenMeteoPreview(client).search('Abidjan'))!;
      expect(weather.daily.length, 2);
      expect(weather.hourly.length, 2);
      expect(weather.hourly.first.precipitation, 3);
      expect(weather.hourly.first.pop, 0.5);
      expect(weather.hourly.last.icon, '01n');
      expect(weather.hourly.last.wind, 4);
      expect(weather.hourly.last.dateTime.hour, 0);
    },
  );
}
