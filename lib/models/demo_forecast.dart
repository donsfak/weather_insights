import 'current_conditions.dart';
import 'weather_model.dart';

WeatherModel demoForecast(DateTime now) {
  final utc = now.toUtc();
  final start = DateTime.utc(utc.year, utc.month, utc.day, utc.hour);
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
          'icon':
              "${rain ? '10' : '02'}${time.hour >= 6 && time.hour < 18 ? 'd' : 'n'}",
        },
      ],
    };
  });
  return WeatherModel.fromJson(
    {
      'city': {
        'name': 'Abidjan',
        'timezone': 0,
        'sunset':
            DateTime.utc(
              utc.year,
              utc.month,
              utc.day,
              18,
            ).millisecondsSinceEpoch ~/
            1000,
        'coord': {'lat': 5.35, 'lon': -4.0},
      },
      'list': slots,
    },
    uvMaxByDate: {utc.toIso8601String().substring(0, 10): 6},
    current: CurrentConditions.fromJson({
      ...slots.first,
      'dt': utc.millisecondsSinceEpoch ~/ 1000,
    }),
    fetchedAt: utc,
  );
}
