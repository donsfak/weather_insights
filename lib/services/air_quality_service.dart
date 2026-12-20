import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../services/config.dart';
import '../models/air_quality_model.dart';
import '../utils/exceptions.dart';
import '../utils/retry_utils.dart';
import 'cache_service.dart';

class AirQualityService {
  final WeatherApi api;
  final http.Client client;

  AirQualityService({http.Client? client, this.api = WeatherApi.configured})
    : client = client ?? http.Client();

  Future<AirQualityModel?> fetchAirQuality(double lat, double lon) async {
    if (!api.available) return null;
    try {
      final url = api.endpoint('air', {'lat': '$lat', 'lon': '$lon'});
      final cached = await CacheService.getCachedAirQuality(lat, lon);
      if (cached != null) return cached;
      final response = await RetryUtils.retry(
        () => client.get(url).timeout(const Duration(seconds: 10)),
        shouldRetry: (e) => e is SocketException || e is http.ClientException,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aqi = AirQualityModel.fromJson(data);

        // Cache the result
        try {
          await CacheService.saveAirQuality(lat, lon, aqi);
        } catch (e) {
          // ignore: avoid_print
          print('[AirQualityService] Cache save error: $e');
        }

        return aqi;
      } else {
        throw ApiException(
          response.statusCode,
          'Failed to fetch air quality data',
        );
      }
    } on SocketException {
      throw NetworkException('No internet connection');
    } catch (e) {
      if (e is WeatherException) rethrow;
      throw WeatherException('Unexpected error: $e');
    }
  }
}
