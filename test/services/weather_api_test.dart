import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:weather_insights_app/services/config.dart';
import 'package:weather_insights_app/services/location_search_service.dart';
import 'package:weather_insights_app/services/weather_service.dart';

void main() {
  const api = WeatherApi('https://weather.example');
  test('Only public origin configuration is accepted', () {
    expect(api.available, isTrue);
    for (final origin in [
      '',
      'http://weather.example',
      'https://user@weather.example',
      'https://weather.example/api',
      'https://weather.example?token=x',
    ]) {
      expect(WeatherApi(origin).available, isFalse);
    }
    expect(api.tiles, 'https://weather.example/v1/tiles/{z}/{x}/{y}.png');
  });
  test('City lookup and coordinates use the configured server', () async {
    final urls = <Uri>[];
    final client = MockClient((req) async {
      urls.add(req.url);
      return req.url.path.endsWith('locations')
          ? http.Response('[]', 200)
          : http.Response('', 404);
    });
    addTearDown(client.close);
    await LocationSearchService(
      client: client,
      api: api,
    ).searchLocations('Saint-Étienne & Loire');
    await WeatherService(client: client, api: api).fetchWeatherByCoords(0, 2);
    expect(urls.first.path, '/v1/locations');
    expect(urls.first.queryParameters, {'q': 'Saint-Étienne & Loire'});
    expect(urls.last.path, '/v1/forecast');
    expect(urls.last.queryParameters, {'lat': '0.0', 'lon': '2.0'});
    expect(urls.every((url) => url.origin == api.origin), isTrue);
  });
}
