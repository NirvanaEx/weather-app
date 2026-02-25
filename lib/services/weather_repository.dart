import '../model/hourly_weather.dart';
import '../model/weather_forecast.dart';
import 'open_meteo_api_client.dart';
import 'weather_local_cache.dart';

class WeatherRepository {
  WeatherRepository({required this.apiClient, required this.localCache});

  final OpenMeteoApiClient apiClient;
  final WeatherLocalCache localCache;

  Future<WeatherForecast> fetchForecast({
    required double latitude,
    required double longitude,
  }) async {
    final raw = await apiClient.fetchForecast(
      latitude: latitude,
      longitude: longitude,
    );
    await localCache.saveRawForecast(raw);
    return _mapForecast(raw);
  }

  Future<WeatherForecast?> readCachedForecast() async {
    final raw = await localCache.readRawForecast();
    if (raw == null) {
      return null;
    }
    return _mapForecast(raw);
  }

  WeatherForecast _mapForecast(Map<String, dynamic> json) {
    final hourly = json['hourly'];
    if (hourly is! Map<String, dynamic>) {
      throw Exception('Forecast is missing hourly payload.');
    }

    final times = _asList(hourly['time']);
    final temperature = _asList(hourly['temperature_2m']);
    final precipitationProbability =
        _asList(hourly['precipitation_probability']);
    final precipitation = _asList(hourly['precipitation']);
    final cloudCover = _asList(hourly['cloud_cover']);
    final visibility = _asList(hourly['visibility']);
    final wind10 = _asList(hourly['wind_speed_10m']);
    final wind80 = _asList(hourly['wind_speed_80m']);
    final wind120 = _asList(hourly['wind_speed_120m']);
    final wind180 = _asList(hourly['wind_speed_180m']);
    final direction10 = _asList(hourly['wind_direction_10m']);
    final direction80 = _asList(hourly['wind_direction_80m']);
    final direction120 = _asList(hourly['wind_direction_120m']);
    final direction180 = _asList(hourly['wind_direction_180m']);
    final gust10 = _asList(hourly['wind_gusts_10m']);

    final length = times.length;
    final hours = <HourlyWeather>[];

    for (var i = 0; i < length; i++) {
      final parsedTime = DateTime.tryParse(times[i].toString());
      if (parsedTime == null) {
        continue;
      }

      hours.add(
        HourlyWeather(
          time: parsedTime,
          temperatureC: _toDouble(temperature, i),
          precipitationProbability: _toDouble(precipitationProbability, i),
          precipitationMm: _toDouble(precipitation, i),
          cloudCover: _toDouble(cloudCover, i),
          visibilityM: _toDouble(visibility, i),
          windSpeedByHeight: <int, double>{
            10: _toDouble(wind10, i),
            80: _toDouble(wind80, i),
            120: _toDouble(wind120, i),
            180: _toDouble(wind180, i),
          },
          windDirectionByHeight: <int, double>{
            10: _toDouble(direction10, i),
            80: _toDouble(direction80, i),
            120: _toDouble(direction120, i),
            180: _toDouble(direction180, i),
          },
          windGust10m: _toDouble(gust10, i),
        ),
      );
    }

    if (hours.isEmpty) {
      throw Exception('No usable weather hours returned by API.');
    }

    final latitude = (json['latitude'] as num?)?.toDouble() ?? 0;
    final longitude = (json['longitude'] as num?)?.toDouble() ?? 0;

    return WeatherForecast(
      latitude: latitude,
      longitude: longitude,
      timezone: json['timezone']?.toString() ?? 'auto',
      hourly: hours,
      receivedAt: DateTime.now(),
    );
  }

  List<dynamic> _asList(dynamic value) {
    if (value is List<dynamic>) {
      return value;
    }
    return <dynamic>[];
  }

  double _toDouble(List<dynamic> values, int index) {
    if (index < 0 || index >= values.length) {
      return 0;
    }

    final source = values[index];
    if (source is num) {
      return source.toDouble();
    }

    return double.tryParse(source.toString()) ?? 0;
  }
}
