import 'package:dio/dio.dart';

class OpenMeteoApiClient {
  OpenMeteoApiClient(this._dio);

  final Dio _dio;

  static const _endpoint = 'https://api.open-meteo.com/v1/forecast';

  Future<Map<String, dynamic>> fetchForecast({
    required double latitude,
    required double longitude,
    int forecastDays = 3,
  }) async {
    final response = await _dio.get<dynamic>(
      _endpoint,
      queryParameters: <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
        'timezone': 'auto',
        'forecast_days': forecastDays,
        'wind_speed_unit': 'ms',
        'hourly': <String>[
          'temperature_2m',
          'precipitation_probability',
          'precipitation',
          'cloud_cover',
          'visibility',
          'wind_speed_10m',
          'wind_speed_80m',
          'wind_speed_120m',
          'wind_speed_180m',
          'wind_direction_10m',
          'wind_direction_80m',
          'wind_direction_120m',
          'wind_direction_180m',
          'wind_gusts_10m',
        ].join(','),
      },
    );

    if (response.statusCode != 200 || response.data is! Map<String, dynamic>) {
      throw Exception('Failed to load weather forecast data.');
    }

    return response.data as Map<String, dynamic>;
  }
}
