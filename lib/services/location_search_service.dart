import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/config.dart';

class LocationSearchService {
  final http.Client client;
  final WeatherApi api;

  LocationSearchService({http.Client? client, this.api = WeatherApi.configured})
    : client = client ?? http.Client();

  /// Search for locations by name
  /// Returns list of locations with city, state, country, lat, lon
  Future<List<LocationResult>> searchLocations(String query) async {
    if (!api.available || query.trim().isEmpty) return [];

    try {
      final url = api.endpoint('locations', {'q': query.trim()});
      final response = await client
          .get(url)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        return data.map((json) => LocationResult.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      // ignore: avoid_print
      print('[LocationSearchService] Error: $e');
      return [];
    }
  }
}

class LocationResult {
  final String name;
  final String? state;
  final String country;
  final double lat;
  final double lon;

  LocationResult({
    required this.name,
    this.state,
    required this.country,
    required this.lat,
    required this.lon,
  });

  factory LocationResult.fromJson(Map<String, dynamic> json) {
    return LocationResult(
      name: json['name'],
      state: json['state'],
      country: json['country'],
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
    );
  }

  String get displayName {
    if (state != null && state!.isNotEmpty) {
      return '$name, $state, $country';
    }
    return '$name, $country';
  }
}
