import 'hourly_weather.dart';

class WeatherForecast {
  const WeatherForecast({
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.hourly,
    required this.receivedAt,
  });

  final double latitude;
  final double longitude;
  final String timezone;
  final List<HourlyWeather> hourly;
  final DateTime receivedAt;

  HourlyWeather get current {
    final now = DateTime.now();
    for (final hour in hourly) {
      if (!hour.time.isBefore(now)) {
        return hour;
      }
    }
    return hourly.first;
  }
}
