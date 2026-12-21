import 'package:weather_insights_app/services/config.dart';
import 'dart:async';
import 'package:weather_insights_app/services/cache_service.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:http/http.dart' as http;
import 'package:weather_insights_app/services/weather_service.dart';
import 'package:weather_insights_app/models/weather_model.dart';
import 'package:weather_insights_app/utils/exceptions.dart';
import 'package:weather_insights_app/models/cache_models.dart';
import 'package:hive/hive.dart';
import '../mocks.mocks.dart';

void main() {
  group('WeatherService', () {
    late WeatherService weatherService;
    late MockClient mockClient;

    setUpAll(() async {
      // Initialize Hive for testing
      final tempDir = await Directory.systemTemp.createTemp();
      Hive.init(tempDir.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(CachedWeatherAdapter());
      }
    });

    setUp(() async {
      mockClient = MockClient();
      weatherService = WeatherService(
        client: mockClient,
        api: const WeatherApi('https://weather.example'),
      );
      await Hive.deleteFromDisk(); // Clear cache before each test
    });

    group('fetchWeather by city', () {
      test('returns WeatherModel when API call is successful', () async {
        // Arrange
        final mockResponse = File(
          'test/fixtures/weather_response.json',
        ).readAsStringSync();

        when(mockClient.get(any)).thenAnswer((invocation) async {
          final uri = invocation.positionalArguments.first as Uri;
          if (uri.host == 'api.open-meteo.com') {
            return http.Response(
              '{"daily":{"time":["2022-08-30","2022-08-31"],"uv_index_max":[4,0]}}',
              200,
            );
          }
          if (uri.path == '/v1/current') {
            return http.Response(
              '{"dt":1661871600,"main":{"temp":20.5,"feels_like":19,"pressure":1013,"humidity":72},"wind":{"speed":3.5},"weather":[{"icon":"02d","description":"few clouds"}]}',
              200,
            );
          }
          return http.Response(mockResponse, 200);
        });

        // Act
        final result = await weatherService.fetchWeather('London');

        // Assert
        expect(result, isA<WeatherModel>());
        expect(result?.city, 'Zocca');
        expect(result?.daily, isNotEmpty);
        expect(result?.current?.temp, 20.5);
        final cached = await CacheService.getCachedWeather('London');
        expect(cached?.current?.timestamp, result?.current?.timestamp);
        expect(cached?.fetchedAt, result?.fetchedAt);
        expect(cached?.offsetSeconds, 7200);
        expect(cached?.uvMaxAt(DateTime.utc(2022, 8, 30, 21, 59)), 4);
        expect(cached?.uvMaxAt(DateTime.utc(2022, 8, 30, 22)), 0);
        expect(cached?.uvMaxAt(DateTime.utc(2022, 8, 31, 22)), isNull);
      });

      test('returns null when API call fails with 404', () async {
        // Arrange
        when(
          mockClient.get(any),
        ).thenAnswer((_) async => http.Response('Not Found', 404));

        // Act
        final result = await weatherService.fetchWeather('InvalidCity');

        // Assert
        expect(result, isNull);
      });

      test('throws NetworkException when network error occurs', () async {
        // Arrange
        when(
          mockClient.get(any),
        ).thenThrow(const SocketException('No Internet'));

        // Act & Assert
        expect(
          () => weatherService.fetchWeather('London'),
          throwsA(isA<NetworkException>()),
        );
      });
    });

    test('Late response cannot replace a newer refresh in Hive', () async {
      final fixture = File(
        'test/fixtures/weather_response.json',
      ).readAsStringSync();
      final first = Completer<http.Response>();
      final second = Completer<http.Response>();
      var calls = 0;
      when(mockClient.get(any)).thenAnswer((invocation) async {
        final url = invocation.positionalArguments.first as Uri;
        if (url.host != 'weather.example' || url.path != '/v1/forecast') {
          return http.Response('', 503);
        }
        return ++calls == 1 ? first.future : second.future;
      });
      final oldRequest = weatherService.fetchWeather('Zocca', refresh: true);
      final other = WeatherService(
        client: mockClient,
        api: const WeatherApi('https://weather.example'),
      );
      final newRequest = other.fetchWeather('zocca', refresh: true);
      second.complete(http.Response(fixture.replaceAll('296.76', '27.0'), 200));
      final forecast = await newRequest;
      expect(forecast!.hourly.first.temp, 27);
      expect(forecast.current, isNull);
      first.complete(http.Response(fixture, 200));
      expect((await oldRequest)!.hourly.first.temp, 296.76);
      await Hive.close();
      expect(
        (await CacheService.getCachedWeather('ZOCCA'))!.hourly.first.temp,
        27,
      );
      expect(calls, 2);
    });

    test(
      'A cache hit during a refresh does not invalidate the network write',
      () async {
        final fixture = File(
          'test/fixtures/weather_response.json',
        ).readAsStringSync();
        final pending = Completer<http.Response>();
        var calls = 0;
        when(mockClient.get(any)).thenAnswer((invocation) async {
          final url = invocation.positionalArguments.first as Uri;
          if (url.host != 'weather.example' || url.path != '/v1/forecast') {
            return http.Response('', 503);
          }
          if (++calls == 1) return http.Response(fixture, 200);
          return pending.future;
        });
        await weatherService.fetchWeather('Zocca');
        final refresh = weatherService.fetchWeather('Zocca', refresh: true);
        final cached = await weatherService.fetchWeather('Zocca');
        expect(cached!.hourly.first.temp, 296.76);
        pending.complete(
          http.Response(fixture.replaceAll('296.76', '24.0'), 200),
        );
        await refresh;
        expect(
          (await CacheService.getCachedWeather('Zocca'))!.hourly.first.temp,
          24,
        );
        expect(calls, 2);
      },
    );

    group('fetchWeatherByCoords', () {
      test('returns WeatherModel when API call is successful', () async {
        // Arrange
        final mockResponse = File(
          'test/fixtures/weather_response.json',
        ).readAsStringSync();

        when(mockClient.get(any)).thenAnswer((invocation) async {
          final uri = invocation.positionalArguments.first as Uri;
          if (uri.host == 'api.open-meteo.com') {
            return http.Response('{"daily":{"uv_index_max":[4]}}', 200);
          }
          return http.Response(mockResponse, 200);
        });

        // Act
        final result = await weatherService.fetchWeatherByCoords(
          51.5085,
          -0.1257,
        );

        // Assert
        expect(result, isA<WeatherModel>());
        expect(result?.city, 'Zocca');
        await weatherService.fetchWeatherByCoords(48.8566, 2.3522);
        final box = await Hive.openBox<CachedWeather>(CacheService.WEATHER_BOX);
        expect(box.isEmpty, isTrue);
      });
    });
  });
}
