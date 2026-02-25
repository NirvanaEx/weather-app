import '../core/constants/weather_constants.dart';

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.temperatureC,
    required this.precipitationProbability,
    required this.precipitationMm,
    required this.cloudCover,
    required this.visibilityM,
    required this.windSpeedByHeight,
    required this.windDirectionByHeight,
    required this.windGust10m,
  });

  final DateTime time;
  final double temperatureC;
  final double precipitationProbability;
  final double precipitationMm;
  final double cloudCover;
  final double visibilityM;
  final Map<int, double> windSpeedByHeight;
  final Map<int, double> windDirectionByHeight;
  final double windGust10m;

  double windSpeedAt(double heightMeters) {
    final sorted = windSpeedByHeight.keys.toList()..sort();
    if (sorted.isEmpty) {
      return 0;
    }

    if (heightMeters <= sorted.first) {
      return windSpeedByHeight[sorted.first] ?? 0;
    }

    if (heightMeters >= sorted.last) {
      return windSpeedByHeight[sorted.last] ?? 0;
    }

    for (var i = 0; i < sorted.length - 1; i++) {
      final low = sorted[i];
      final high = sorted[i + 1];
      if (heightMeters >= low && heightMeters <= high) {
        final lowValue = windSpeedByHeight[low] ?? 0;
        final highValue = windSpeedByHeight[high] ?? 0;
        final ratio = (heightMeters - low) / (high - low);
        return lowValue + (highValue - lowValue) * ratio;
      }
    }

    return windSpeedByHeight[sorted.first] ?? 0;
  }

  double windDirectionAt(double heightMeters) {
    final sorted = windDirectionByHeight.keys.toList()..sort();
    if (sorted.isEmpty) {
      return 0;
    }

    var nearest = sorted.first;
    var minDistance = (heightMeters - nearest).abs();
    for (final value in sorted.skip(1)) {
      final distance = (heightMeters - value).abs();
      if (distance < minDistance) {
        nearest = value;
        minDistance = distance;
      }
    }
    return windDirectionByHeight[nearest] ?? 0;
  }

  double temperatureAt(double heightMeters) {
    const surfaceLevelMeters = 2.0;
    const lapseRate = 0.0065; // ~6.5 C per km
    final deltaMeters = heightMeters - surfaceLevelMeters;
    return temperatureC - deltaMeters * lapseRate;
  }

  double windGustAt(double heightMeters) {
    final reference10m = windSpeedByHeight[10] ?? windSpeedAt(10);
    if (reference10m <= 0) {
      return windGust10m;
    }

    final scaled = windGust10m * (windSpeedAt(heightMeters) / reference10m);
    return scaled.clamp(0.0, windGust10m * 2.5).toDouble();
  }

  bool isInterpolatedHeight(double heightMeters) {
    return !WeatherConstants.presetHeightsMeters.contains(heightMeters.round());
  }

  double get visibilityKm => visibilityM / 1000;
}
