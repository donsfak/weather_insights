import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/air_quality_model.dart';
import '../models/weather_model.dart';
import '../services/air_quality_service.dart';
import '../services/weather_service.dart';
import '../utils/exceptions.dart';

enum ForecastError { empty, missingServer, unknown, offline, failed }

class ForecastController extends ChangeNotifier {
  final WeatherService service;
  final AirQualityService air;
  ForecastController(this.service, this.air);
  int _generation = 0;
  WeatherModel? weather;
  AirQualityModel? quality;
  ForecastError? error;
  bool loading = false;
  bool demo = false;
  String query = '';

  void reset([WeatherModel? preview]) {
    _generation++;
    query = '';
    demo = preview != null;
    weather = preview;
    quality = null;
    error = null;
    loading = false;
    notifyListeners();
  }

  Future<WeatherModel?> search(String input, {bool refresh = false}) async {
    final id = ++_generation;
    query = input.trim();
    if (!refresh || demo) {
      weather = null;
      quality = null;
    }
    demo = false;
    error = query.isEmpty
        ? ForecastError.empty
        : !service.configured
        ? ForecastError.missingServer
        : null;
    loading = error == null;
    notifyListeners();
    if (!loading) return null;
    try {
      final result = await service.fetchWeather(query, refresh: refresh);
      if (id != _generation) return null;
      if (result == null || result.daily.isEmpty) {
        error = ForecastError.unknown;
      } else {
        weather = result;
        quality = null;
        unawaited(_loadAir(result, id));
        return result;
      }
    } on NetworkException {
      if (id == _generation) error = ForecastError.offline;
    } catch (_) {
      if (id == _generation) error = ForecastError.failed;
    } finally {
      if (id == _generation) {
        loading = false;
        notifyListeners();
      }
    }
    return null;
  }

  Future<void> _loadAir(WeatherModel data, int id) async {
    try {
      final result = await air.fetchAirQuality(data.lat, data.lon);
      if (id != _generation) return;
      quality = result;
      notifyListeners();
    } catch (_) {
      // The forecast remains usable without this optional measurement.
    }
  }

  @override
  void dispose() {
    _generation++;
    service.client.close();
    air.client.close();
    super.dispose();
  }
}
