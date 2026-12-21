import '../models/current_conditions.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../services/config.dart';
import 'cache_service.dart';
import 'open_meteo_preview.dart';
import '../models/weather_model.dart';
import '../utils/exceptions.dart';
import '../utils/retry_utils.dart';

class WeatherService {
  final http.Client client;

  // Shared across service instances, like the underlying Hive box.
  static final Map<String, Object> _pending = {};
  final WeatherApi api;
  bool get preview => kDebugMode && api.origin.isEmpty;
  bool get configured => api.available || preview;
  WeatherService({http.Client? client, this.api = WeatherApi.configured})
    : client = client ?? http.Client();

  /// If [lat] and [lon] are provided, query by coordinates; otherwise use city name.
  Future<WeatherModel?> fetchWeather(
    String city, {
    double? lat,
    double? lon,
    bool refresh = false,
  }) async {
    if (!configured) {
      throw WeatherException('Weather API not configured');
    }

    // GPS lookups are transient. Never persist the coordinates or response.
    if (lat != null && lon != null) {
      if (preview) return null;
      return _download(city, lat: lat, lon: lon);
    }
    final cacheKey =
        '${preview ? 'open-meteo:' : ''}${city.trim().toLowerCase()}';
    if (!refresh) {
      final cached = await CacheService.getCachedWeather(cacheKey);
      if (cached != null) return cached;
    }
    // Only a new network request can supersede an in-flight refresh.
    final ticket = Object();
    _pending[cacheKey] = ticket;
    bool current() => identical(_pending[cacheKey], ticket);
    try {
      final result = preview
          ? await OpenMeteoPreview(client).search(city.trim())
          : await _download(city.trim());
      if (result != null && result.daily.isNotEmpty && current()) {
        try {
          await CacheService.saveWeather(cacheKey, result, isCurrent: current);
        } catch (e) {
          debugPrint('Weather cache unavailable: ${e.runtimeType}');
        }
      }
      return result;
    } finally {
      if (current()) _pending.remove(cacheKey);
    }
  }

  Future<WeatherModel?> _download(
    String city, {
    double? lat,
    double? lon,
  }) async {
    final url = api.endpoint(
      'forecast',
      lat != null && lon != null ? {'lat': '$lat', 'lon': '$lon'} : {'q': city},
    );
    try {
      final response = await RetryUtils.retry(
        () => client.get(url).timeout(const Duration(seconds: 10)),
        shouldRetry: (e) => e is SocketException || e is http.ClientException,
      );

      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));

        final coords = data['city']['coord'];
        final y = lat ?? (coords['lat'] as num).toDouble();
        final x = lon ?? (coords['lon'] as num).toDouble();
        final (uvIndex, current) = await (
          _fetchUVIndex(y, x),
          _fetchCurrent(y, x),
        ).wait;
        return WeatherModel.fromJson(
          data,
          uvMaxByDate: uvIndex,
          current: current,
          fetchedAt: DateTime.now().toUtc(),
        );
      } else if (response.statusCode == 404) {
        return null; // City not found
      } else {
        throw ApiException(response.statusCode, 'Failed to fetch weather data');
      }
    } on http.ClientException {
      throw NetworkException("Connection failed");
    } on SocketException {
      throw NetworkException('No internet connection');
    } catch (e) {
      if (e is WeatherException) rethrow;
      throw WeatherException('Unexpected error: $e');
    }
  }

  Future<CurrentConditions?> _fetchCurrent(double lat, double lon) async {
    try {
      final url = api.endpoint('current', {'lat': '$lat', 'lon': '$lon'});
      final response = await client
          .get(url)
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        return CurrentConditions.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)),
        );
      }
    } catch (error) {
      debugPrint('Current conditions unavailable: ${error.runtimeType}');
    }
    return null;
  }

  Future<Map<String, double>> _fetchUVIndex(double lat, double lon) async {
    try {
      final uvUrl = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&daily=uv_index_max&timezone=auto&forecast_days=2',
      );

      final response = await client
          .get(uvUrl)
          .timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = json.decode(utf8.decode(response.bodyBytes));
        final dates = data['daily']['time'] as List;
        final values = data['daily']['uv_index_max'] as List;
        return {
          for (var i = 0; i < dates.length && i < values.length; i++)
            if (dates[i] is String && values[i] is num && values[i] >= 0)
              dates[i] as String: (values[i] as num).toDouble(),
        };
      }
      return const {};
    } catch (e) {
      debugPrint('UV index unavailable: ${e.runtimeType}');
      return const {};
    }
  }

  Future<WeatherModel?> fetchWeatherByCoords(double lat, double lon) async {
    return fetchWeather('', lat: lat, lon: lon);
  }
}
