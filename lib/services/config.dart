import 'package:flutter/foundation.dart';

/// Only a public origin is ever compiled into Flutter.
class WeatherApi {
  static const configured = WeatherApi(
    String.fromEnvironment('WEATHER_API_URL'),
  );
  final String origin;
  const WeatherApi(this.origin);

  bool get available {
    final url = Uri.tryParse(origin);
    if (url == null ||
        !url.hasAuthority ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasQuery ||
        url.hasFragment ||
        (url.path.isNotEmpty && url.path != '/')) {
      return false;
    }
    return url.scheme == 'https' ||
        (kDebugMode &&
            url.scheme == 'http' &&
            const {
              '127.0.0.1',
              'localhost',
              '10.0.2.2',
              '::1',
            }.contains(url.host));
  }

  Uri endpoint(String route, Map<String, String> params) {
    if (!available) throw StateError('Missing weather API origin');
    return Uri.parse(
      origin,
    ).replace(path: '/v1/$route', queryParameters: params);
  }

  String get tiles => '${Uri.parse(origin).origin}/v1/tiles/{z}/{x}/{y}.png';
}
