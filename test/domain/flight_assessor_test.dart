import 'package:aeroclime_uav/model/flight_status.dart';
import 'package:aeroclime_uav/model/flight_thresholds.dart';
import 'package:aeroclime_uav/model/hourly_weather.dart';
import 'package:aeroclime_uav/services/flight_assessor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const assessor = FlightAssessor();
  const thresholds = FlightThresholds.defaults;

  HourlyWeather sample({
    required double wind,
    required double gust,
    required double precipitationProbability,
    required double visibilityKm,
    required double temperature,
  }) {
    return HourlyWeather(
      time: DateTime(2026, 2, 21, 12),
      temperatureC: temperature,
      precipitationProbability: precipitationProbability,
      precipitationMm: 0,
      cloudCover: 20,
      visibilityM: visibilityKm * 1000,
      windSpeedByHeight: <int, double>{10: wind, 80: wind, 120: wind, 180: wind},
      windDirectionByHeight: const <int, double>{10: 180, 80: 180, 120: 180, 180: 180},
      windGust10m: gust,
    );
  }

  test('Returns notGood when wind exceeds threshold', () {
    final result = assessor.assess(
      hour: sample(
        wind: 10,
        gust: 10,
        precipitationProbability: 20,
        visibilityKm: 8,
        temperature: 20,
      ),
      selectedHeightMeters: 120,
      thresholds: thresholds,
    );

    expect(result.status, FlightStatus.notGood);
    expect(result.reasons.first, contains('Ветер'));
  });

  test('Returns caution when values are close to threshold', () {
    final result = assessor.assess(
      hour: sample(
        wind: 7.2,
        gust: 9,
        precipitationProbability: 25,
        visibilityKm: 3.2,
        temperature: 20,
      ),
      selectedHeightMeters: 120,
      thresholds: thresholds,
    );

    expect(result.status, FlightStatus.caution);
  });

  test('Returns good when all values are safe', () {
    final result = assessor.assess(
      hour: sample(
        wind: 4,
        gust: 6,
        precipitationProbability: 10,
        visibilityKm: 10,
        temperature: 22,
      ),
      selectedHeightMeters: 120,
      thresholds: thresholds,
    );

    expect(result.status, FlightStatus.good);
  });
}
