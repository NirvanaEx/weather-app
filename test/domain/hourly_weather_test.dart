import 'package:aeroclime_uav/model/hourly_weather.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Interpolates wind speed between model heights', () {
    final weather = HourlyWeather(
      time: DateTime(2026, 2, 21, 12),
      temperatureC: 20,
      precipitationProbability: 10,
      precipitationMm: 0,
      cloudCover: 20,
      visibilityM: 10000,
      windSpeedByHeight: <int, double>{10: 4, 80: 8, 120: 10, 180: 14},
      windDirectionByHeight: <int, double>{10: 90, 80: 95, 120: 100, 180: 110},
      windGust10m: 6,
    );

    expect(weather.windSpeedAt(100), closeTo(9, 0.001));
    expect(weather.windSpeedAt(5), 4);
    expect(weather.windSpeedAt(220), 14);
    expect(weather.windGustAt(100), closeTo(13.5, 0.01));
    expect(weather.temperatureAt(120), closeTo(19.23, 0.01));
    expect(weather.isInterpolatedHeight(80), isFalse);
    expect(weather.isInterpolatedHeight(95), isTrue);
  });
}
