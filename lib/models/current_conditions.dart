/// Provider timestamp is an instant, independent of the phone's time zone.
class CurrentConditions {
  final DateTime timestamp;
  final double temp, feelsLike, wind;
  final int humidity, pressure;
  final String icon, condition;

  const CurrentConditions({
    required this.timestamp,
    required this.temp,
    required this.feelsLike,
    required this.wind,
    required this.humidity,
    required this.pressure,
    required this.icon,
    required this.condition,
  });

  factory CurrentConditions.fromJson(Map<String, dynamic> json) {
    final main = json['main'];
    final weather = json['weather'][0];
    return CurrentConditions(
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (json['dt'] as int) * 1000,
        isUtc: true,
      ),
      temp: (main['temp'] as num).toDouble(),
      feelsLike: (main['feels_like'] as num).toDouble(),
      wind: (json['wind']['speed'] as num).toDouble(),
      humidity: (main['humidity'] as num).round(),
      pressure: (main['pressure'] as num).round(),
      icon: weather['icon'],
      condition: weather['description'],
    );
  }

  Map<String, dynamic> toJson() => {
    'dt': timestamp.millisecondsSinceEpoch ~/ 1000,
    'main': {
      'temp': temp,
      'feels_like': feelsLike,
      'humidity': humidity,
      'pressure': pressure,
    },
    'wind': {'speed': wind},
    'weather': [
      {'icon': icon, 'description': condition},
    ],
  };
}
