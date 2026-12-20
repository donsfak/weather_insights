import 'weather_model.dart';

WeatherModel demoForecast(DateTime now) {
  final start = DateTime.utc(now.year, now.month, now.day, now.hour);
  final slots = List.generate(40, (index) {
    final time = start.add(Duration(hours: 3 * index));
    final temp = [24, 23, 24, 27, 30, 31, 29, 26][time.hour ~/ 3] - index ~/ 16;
    final rain = index % 9 == 4;
    return {
      'dt_txt': time.toIso8601String().substring(0, 19).replaceFirst('T', ' '),
      'main': {
        'temp': temp,
        'feels_like': temp + 2,
        'humidity': rain ? 89 : 72,
        'pressure': 1012,
      },
      'wind': {'speed': 3.2, 'deg': 210},
      'pop': rain ? 0.8 : 0.12,
      if (rain) 'rain': {'3h': 2.5},
      'weather': [
        {
          'description': rain ? 'light rain' : 'few clouds',
          'icon': rain ? '10d' : '02d',
        },
      ],
    };
  });
  return WeatherModel.fromJson({
    'city': {
      'name': 'Abidjan',
      'coord': {'lat': 5.35, 'lon': -4.0},
    },
    'list': slots,
  }, uvIndexOverride: 6);
}
