import '../models/current_conditions.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';
import '../utils/exceptions.dart';

/// Keyless, non-commercial test provider. Never receives the device's GPS position.
class OpenMeteoPreview {
  final http.Client client;
  const OpenMeteoPreview(this.client);

  Future<Map<String, dynamic>> _get(Uri uri) async {
    try {
      final response = await client
          .get(uri)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw ApiException(response.statusCode, "Weather unavailable");
      }
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on http.ClientException {
      throw NetworkException('Connection failed');
    } on TimeoutException {
      throw NetworkException('Request timed out');
    }
  }

  Future<WeatherModel?> search(String city) async {
    final places = await _get(
      Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': city,
        'count': '1',
      }),
    );
    final results = places['results'] as List?;
    if (results == null || results.isEmpty) return null;
    final place = results.first;
    final data = await _get(
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': place['latitude'].toString(),
        'longitude': place['longitude'].toString(),
        'forecast_hours': '120',
        'wind_speed_unit': 'ms',
        'timezone': 'auto',
        'daily': 'sunset',
        'current':
            'temperature_2m,apparent_temperature,relative_humidity_2m,pressure_msl,wind_speed_10m,weather_code,is_day',
        'hourly':
            'temperature_2m,apparent_temperature,relative_humidity_2m,pressure_msl,wind_speed_10m,wind_direction_10m,weather_code,precipitation,precipitation_probability,cloud_cover,visibility,is_day',
      }),
    );
    return parse(
      place,
      data['hourly'],
      offset: data['utc_offset_seconds'] ?? 0,
      current: data['current'],
      sunset: (data['daily']?['sunset'] as List?)?.firstOrNull,
    );
  }

  static (String, String) _condition(int code) => switch (code) {
    0 => ('clear sky', '01'),
    1 || 2 => ('few clouds', '02'),
    3 => ('overcast clouds', '04'),
    45 || 48 => ('fog', '50'),
    >= 95 => ('thunderstorm', '11'),
    71 || 73 || 75 || 77 || 85 || 86 => ('snow', '13'),
    _ => ('rain', '10'),
  };

  static CurrentConditions? _current(Map<String, dynamic>? c, int offset) {
    if (c == null) return null;
    try {
      final (name, code) = _condition(c['weather_code']);
      return CurrentConditions(
        timestamp: DateTime.parse(
          '${c["time"]}Z',
        ).subtract(Duration(seconds: offset)),
        temp: (c['temperature_2m'] as num).toDouble(),
        feelsLike: (c['apparent_temperature'] as num).toDouble(),
        humidity: (c['relative_humidity_2m'] as num).round(),
        pressure: (c['pressure_msl'] as num).round(),
        wind: (c['wind_speed_10m'] as num).toDouble(),
        icon: '$code${c["is_day"] == 1 ? "d" : "n"}',
        condition: name,
      );
    } on TypeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  static WeatherModel parse(
    Map<String, dynamic> place,
    Map<String, dynamic> h, {
    int offset = 0,
    String? sunset,
    Map<String, dynamic>? current,
  }) {
    final times = h['time'] as List;
    final slots = <Map<String, dynamic>>[];
    for (int i = 0; i < times.length; i += 3) {
      final (name, code) = _condition(h['weather_code'][i]);
      num rain = 0, probability = 0;
      for (int j = i; j < i + 3 && j < times.length; j++) {
        rain += h['precipitation'][j] as num? ?? 0;
        final pop = h['precipitation_probability'][j] as num? ?? 0;
        if (pop > probability) probability = pop;
      }
      slots.add({
        'dt':
            DateTime.parse('${times[i]}Z').millisecondsSinceEpoch ~/ 1000 -
            offset,
        'main': {
          'temp': h['temperature_2m'][i],
          'feels_like': h['apparent_temperature'][i],
          'humidity': h['relative_humidity_2m'][i],
          'pressure': h['pressure_msl'][i],
        },
        'wind': {
          'speed': h['wind_speed_10m'][i],
          'deg': h['wind_direction_10m'][i],
        },
        'visibility': h['visibility'][i],
        'clouds': {'all': h['cloud_cover'][i]},
        'rain': {'3h': rain},
        'pop': probability / 100,
        'weather': [
          {
            'description': name,
            'icon': '$code${h["is_day"][i] == 1 ? "d" : "n"}',
          },
        ],
      });
    }
    return WeatherModel.fromJson(
      {
        'city': {
          'name': place['name'],
          'timezone': offset,
          if (sunset != null)
            'sunset':
                DateTime.parse('${sunset}Z').millisecondsSinceEpoch ~/ 1000 -
                offset,
          'coord': {'lat': place['latitude'], 'lon': place['longitude']},
        },
        'list': slots,
      },
      current: _current(current, offset),
      fetchedAt: DateTime.now().toUtc(),
    );
  }
}
