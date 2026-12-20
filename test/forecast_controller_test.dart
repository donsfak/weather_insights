import 'package:weather_insights_app/services/config.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_insights_app/controllers/forecast_controller.dart';
import 'package:weather_insights_app/models/demo_forecast.dart';
import 'package:weather_insights_app/models/weather_model.dart';
import 'package:weather_insights_app/models/air_quality_model.dart';
import 'package:weather_insights_app/services/air_quality_service.dart';
import 'package:weather_insights_app/services/weather_service.dart';

class FakeWeather extends WeatherService {
  FakeWeather() : super(api: const WeatherApi('https://weather.example'));
  final pending = <String, Completer<WeatherModel?>>{};
  @override
  Future<WeatherModel?> fetchWeather(
    String city, {
    double? lat,
    double? lon,
    bool refresh = false,
  }) => (pending[city] = Completer<WeatherModel?>()).future;
}

class FailedAir extends AirQualityService {
  @override
  Future<AirQualityModel?> fetchAirQuality(double lat, double lon) async =>
      throw Exception();
}

void main() {
  test(
    'Latest result survives stale response and unavailable air data',
    () async {
      final service = FakeWeather();
      final controller = ForecastController(service, FailedAir());
      addTearDown(controller.dispose);
      final stale = controller.search('Paris');
      final current = controller.search('Abidjan');
      service.pending['Abidjan']!.complete(demoForecast(DateTime.utc(2026)));
      await current;
      service.pending['Paris']!.complete(null);
      await stale;
      expect(controller.weather?.city, 'Abidjan');
      expect(controller.error, isNull);
      expect(controller.loading, isFalse);
    },
  );
  test('Reset invalidates pending requests', () async {
    final service = FakeWeather();
    final controller = ForecastController(service, FailedAir());
    addTearDown(controller.dispose);
    final pending = controller.search('Paris');
    controller.reset();
    service.pending['Paris']!.complete(null);
    await pending;
    expect(controller.error, isNull);
    expect(controller.weather, isNull);
  });
  test('Daily pressure is an average across 8 slots', () {
    expect(demoForecast(DateTime.utc(2026)).daily.first.pressure, 1012);
  });
}
