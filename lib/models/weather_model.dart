import 'current_conditions.dart';

class DailyForecast {
  final DateTime date;
  final double temp;
  final double feelsLike;
  final int humidity;
  final double visibility; // meters -> we'll convert to km in UI
  final double minTemp;
  final double maxTemp;
  final DateTime? sunrise;
  final DateTime? sunset;
  final int pressure;
  final double precipitation;
  final double wind;
  final int windDirection; // degrees
  final int cloudiness; // percent
  final String condition;
  final String icon;

  DailyForecast({
    required this.date,
    required this.temp,
    required this.feelsLike,
    required this.humidity,
    required this.visibility,
    required this.minTemp,
    required this.maxTemp,
    required this.sunrise,
    required this.sunset,
    required this.pressure,
    required this.precipitation,
    required this.wind,
    required this.windDirection,
    required this.cloudiness,
    required this.condition,
    required this.icon,
  });

  factory DailyForecast.fromJson(Map<String, dynamic> json) {
    return DailyForecast(
      date: json['calendarDate'] == null
          ? DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000)
          : DateTime.parse(json['calendarDate']),
      temp: (json['temp']['day'] as num).toDouble(),
      minTemp: (json['temp']['min'] as num).toDouble(),
      maxTemp: (json['temp']['max'] as num).toDouble(),
      condition: json['weather'][0]['main'],
      icon: json['weather'][0]['icon'],
      wind: (json['wind_speed'] as num).toDouble(),
      humidity: (json['humidity'] as num).toInt(),
      sunrise: json['sunrise'] != 0
          ? DateTime.fromMillisecondsSinceEpoch((json['sunrise'] as int) * 1000)
          : null,
      sunset: json['sunset'] != 0
          ? DateTime.fromMillisecondsSinceEpoch((json['sunset'] as int) * 1000)
          : null,
      pressure: (json['pressure'] as num).toInt(),
      precipitation: (json['rain']?['3h'] as num?)?.toDouble() ?? 0.0,
      cloudiness: (json['clouds']?['all'] as num?)?.toInt() ?? 0,
      visibility: (json['visibility'] as num?)?.toDouble() ?? 0.0,
      feelsLike: (json['feels_like'] as num).toDouble(),
      windDirection: (json['wind_deg'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'calendarDate': date.toIso8601String(),
      'dt': date.millisecondsSinceEpoch ~/ 1000,
      'temp': {'day': temp, 'min': minTemp, 'max': maxTemp},
      'weather': [
        {'main': condition, 'icon': icon},
      ],
      'wind_speed': wind,
      'humidity': humidity,
      'sunrise': sunrise != null ? sunrise!.millisecondsSinceEpoch ~/ 1000 : 0,
      'sunset': sunset != null ? sunset!.millisecondsSinceEpoch ~/ 1000 : 0,
      'pressure': pressure,
      'rain': {'3h': precipitation},
      'clouds': {'all': cloudiness},
      'visibility': visibility,
      'feels_like': feelsLike,
      'wind_deg': windDirection,
    };
  }
}

class WeatherModel {
  final CurrentConditions? current;
  final DateTime? fetchedAt;
  final int? offsetSeconds;
  // Provider calendar dates, independent of the phone's time zone.
  final Map<String, double> uvMaxByDate;

  String _cityDate(DateTime instant) =>
      cityTime(instant).toIso8601String().substring(0, 10);

  double? uvMaxAt(DateTime instant) => uvMaxByDate[_cityDate(instant)];

  String conditionCodeAt(DateTime instant) {
    final observation = current;
    if (observation == null) return daily.first.icon;
    final sunset = daily.first.sunset;
    final code = observation.icon;
    if (sunset != null &&
        !instant.isBefore(sunset) &&
        (!observation.timestamp.isAfter(sunset) ||
            _cityDate(observation.timestamp) == _cityDate(sunset)) &&
        code.endsWith('d')) {
      return '${code.substring(0, code.length - 1)}n';
    }
    return code;
  }

  // City wall times use UTC fields to prevent the handset's DST rules
  // from moving forecast slots or changing the calendar day.
  DateTime cityTime(DateTime instant) =>
      instant.toUtc().add(Duration(seconds: offsetSeconds ?? 0));

  final String city;
  final List<DailyForecast> daily;
  final List<HourlyForecast> hourly;

  List<HourlyForecast> get next24Hours {
    if (hourly.isEmpty) return const [];
    final end = hourly.first.dateTime.add(const Duration(hours: 24));
    return hourly.takeWhile((slot) => slot.dateTime.isBefore(end)).toList();
  }

  final List<WeatherAlert> alerts;
  final double lat;
  final double lon;

  WeatherModel({
    this.current,
    this.fetchedAt,
    this.offsetSeconds,
    this.uvMaxByDate = const {},
    required this.city,
    required this.daily,
    required this.hourly,
    this.alerts = const [],
    required this.lat,
    required this.lon,
  });

  factory WeatherModel.fromJson(
    Map<String, dynamic> json, {
    Map<String, double> uvMaxByDate = const {},
    CurrentConditions? current,
    DateTime? fetchedAt,
  }) {
    final int? offset = json['city']['timezone'];
    DateTime localSlot(dynamic entry) {
      final utc = entry['dt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              (entry['dt'] as int) * 1000,
              isUtc: true,
            )
          : DateTime.parse('${entry["dt_txt"]}Z');
      return utc.add(Duration(seconds: offset ?? 0));
    }

    final List<dynamic> list = json['list'];
    final Map<String, List<dynamic>> grouped = {};
    for (var entry in list) {
      final date = localSlot(entry).toIso8601String().substring(0, 10);
      grouped.putIfAbsent(date, () => []).add(entry);
    }
    final List<DailyForecast> daily = [];
    // city sunrise/sunset are in json['city']['sunrise'] (unix), json['city']['sunset'] (unix)
    final int? citySunrise = json['city']?['sunrise'];
    final int? citySunset = json['city']?['sunset'];

    grouped.forEach((date, entries) {
      // compute aggregates across entries for the day
      double sumTemp = 0;
      double minTemp = double.infinity;
      double maxTemp = -double.infinity;
      double sumFeels = 0;
      int sumHumidity = 0;
      double sumVisibility = 0;
      int sumPressure = 0;
      double sumWind = 0;
      int sumWindDir = 0;
      int sumCloud = 0;
      double sumPrecip = 0;
      int count = entries.length;

      for (var e in entries) {
        final main = e['main'];
        final tempVal = (main['temp'] as num).toDouble();
        sumTemp += tempVal;
        minTemp = tempVal < minTemp ? tempVal : minTemp;
        maxTemp = tempVal > maxTemp ? tempVal : maxTemp;
        sumFeels += (main['feels_like'] as num?)?.toDouble() ?? tempVal;
        sumHumidity += (main['humidity'] as num).toInt();
        sumPressure += (main['pressure'] as num).toInt();

        sumVisibility += (e['visibility'] as num?)?.toDouble() ?? 0;
        final windVal = (e['wind']['speed'] as num).toDouble();
        sumWind += windVal;
        sumWindDir += (e['wind']['deg'] as num).toInt();
        sumCloud += (e['clouds']?['all'] as num?)?.toInt() ?? 0;

        // precipitation
        if (e['rain'] != null && e['rain']['3h'] != null) {
          sumPrecip += (e['rain']['3h'] as num).toDouble();
        }
        if (e['snow'] != null && e['snow']['3h'] != null) {
          sumPrecip += (e['snow']['3h'] as num).toDouble();
        }
      }

      final avgTemp = sumTemp / count;
      final avgFeels = sumFeels / count;
      final avgHumidity = (sumHumidity / count).round();
      final avgVisibility = sumVisibility / count;
      final avgPressure = sumPressure ~/ count;
      final avgWind = sumWind / count;
      final avgWindDir = (sumWindDir / count).round();
      final avgCloud = (sumCloud / count).round();

      // choose representative weather entry (noon or first)
      final rep = entries.firstWhere(
        (e) => localSlot(e).hour >= 11 && localSlot(e).hour < 14,
        orElse: () => entries[0],
      );
      final weather = rep['weather'][0];
      final condition = weather['description'] as String;
      final icon = weather['icon'] as String;

      daily.add(
        DailyForecast(
          date: DateTime.parse('${date}T00:00:00Z'),
          temp: avgTemp,
          feelsLike: avgFeels,
          humidity: avgHumidity,
          visibility: avgVisibility,
          minTemp: minTemp == double.infinity ? avgTemp : minTemp,
          maxTemp: maxTemp == -double.infinity ? avgTemp : maxTemp,
          sunrise: citySunrise != null
              ? DateTime.fromMillisecondsSinceEpoch(citySunrise * 1000)
              : null,
          sunset: citySunset != null
              ? DateTime.fromMillisecondsSinceEpoch(citySunset * 1000)
              : null,
          pressure: avgPressure,
          precipitation: sumPrecip,
          wind: avgWind,
          windDirection: avgWindDir,
          cloudiness: avgCloud,
          condition: condition,
          icon: icon,
        ),
      );
    });
    // Build hourly list (flatten entries -> HourlyForecast)
    final List<HourlyForecast> hourly = list.map((e) {
      final dt = localSlot(e);
      final main = e['main'];
      final weather = (e['weather'] as List).isNotEmpty
          ? e['weather'][0]
          : null;
      return HourlyForecast(
        dateTime: dt,
        temp: (main['temp'] as num).toDouble(),
        feelsLike:
            (main['feels_like'] as num?)?.toDouble() ??
            (main['temp'] as num).toDouble(),
        humidity: (main['humidity'] as num?)?.toInt() ?? 0,
        wind: (e['wind']?['speed'] as num?)?.toDouble() ?? 0.0,
        precipitation:
            ((e['rain']?['3h'] as num?)?.toDouble() ?? 0.0) +
            ((e['snow']?['3h'] as num?)?.toDouble() ?? 0.0),
        pop: (e['pop'] as num?)?.toDouble() ?? 0.0,
        condition: weather != null ? (weather['description'] as String) : '',
        icon: weather != null ? (weather['icon'] as String) : '',
      );
    }).toList();

    final List<WeatherAlert> alerts = [];
    if (json['alerts'] != null) {
      alerts.addAll(
        (json['alerts'] as List).map((e) => WeatherAlert.fromJson(e)).toList(),
      );
    }

    return WeatherModel(
      current: current,
      fetchedAt: fetchedAt,
      offsetSeconds: offset,
      uvMaxByDate: uvMaxByDate,
      city: json['city']['name'],
      daily: daily,
      hourly: hourly,
      alerts: alerts,
      lat: (json['city']['coord']['lat'] as num).toDouble(),
      lon: (json['city']['coord']['lon'] as num).toDouble(),
    );
  }

  factory WeatherModel.fromCacheJson(Map<String, dynamic> json) {
    return WeatherModel(
      current: json['current'] == null
          ? null
          : CurrentConditions.fromJson(json['current']),
      fetchedAt: json['fetchedAt'] == null
          ? null
          : DateTime.parse(json['fetchedAt']),
      offsetSeconds: json['offsetSeconds'],
      uvMaxByDate: Map<String, double>.from(json['uvMaxByDate'] ?? const {}),
      city: json['city'],
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
      daily: (json['daily'] as List)
          .map((e) => DailyForecast.fromJson(e))
          .toList(),
      hourly: (json['hourly'] as List)
          .map((e) => HourlyForecast.fromJson(e))
          .toList(),
      alerts: (json['alerts'] as List)
          .map((e) => WeatherAlert.fromCacheJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      'current': current?.toJson(),
      'offsetSeconds': offsetSeconds,
      'uvMaxByDate': uvMaxByDate,
      'fetchedAt': fetchedAt?.toUtc().toIso8601String(),
      'lat': lat,
      'lon': lon,
      'daily': daily.map((e) => e.toJson()).toList(),
      'hourly': hourly.map((e) => e.toJson()).toList(),
      'alerts': alerts.map((e) => e.toJson()).toList(),
    };
  }
}

class HourlyForecast {
  final DateTime dateTime;
  final double temp;
  final double feelsLike;
  final int humidity;
  final double wind;
  final double precipitation;
  final double pop; // Probability of precipitation (0-1)
  final String condition;
  final String icon;

  HourlyForecast({
    required this.dateTime,
    required this.temp,
    required this.feelsLike,
    required this.humidity,
    required this.wind,
    required this.precipitation,
    required this.pop,
    required this.condition,
    required this.icon,
  });

  factory HourlyForecast.fromJson(Map<String, dynamic> json) {
    return HourlyForecast(
      dateTime: DateTime.parse(json['dateTime']),
      temp: (json['temp'] as num).toDouble(),
      feelsLike: (json['feelsLike'] as num).toDouble(),
      humidity: (json['humidity'] as num).toInt(),
      wind: (json['wind'] as num).toDouble(),
      precipitation: (json['precipitation'] as num).toDouble(),
      pop: (json['pop'] as num?)?.toDouble() ?? 0.0,
      condition: json['condition'],
      icon: json['icon'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dateTime': dateTime.toIso8601String(),
      'temp': temp,
      'feelsLike': feelsLike,
      'humidity': humidity,
      'wind': wind,
      'precipitation': precipitation,
      'pop': pop,
      'condition': condition,
      'icon': icon,
    };
  }
}

class WeatherAlert {
  final String sender;
  final String event;
  final DateTime start;
  final DateTime end;
  final String description;

  WeatherAlert({
    required this.sender,
    required this.event,
    required this.start,
    required this.end,
    required this.description,
  });

  factory WeatherAlert.fromJson(Map<String, dynamic> json) {
    return WeatherAlert(
      sender: json['sender_name'] ?? 'Unknown Sender',
      event: json['event'] ?? 'Weather Alert',
      start: DateTime.fromMillisecondsSinceEpoch((json['start'] as int) * 1000),
      end: DateTime.fromMillisecondsSinceEpoch((json['end'] as int) * 1000),
      description: json['description'] ?? '',
    );
  }

  factory WeatherAlert.fromCacheJson(Map<String, dynamic> json) {
    return WeatherAlert(
      sender: json['sender'],
      event: json['event'],
      start: DateTime.parse(json['start']),
      end: DateTime.parse(json['end']),
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sender': sender,
      'event': event,
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'description': description,
    };
  }
}
