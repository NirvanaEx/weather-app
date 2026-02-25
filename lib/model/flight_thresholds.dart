class FlightThresholds {
  const FlightThresholds({
    required this.maxWindSpeedMs,
    required this.maxGustMs,
    required this.maxPrecipitationProbability,
    required this.minVisibilityKm,
    required this.minTemperatureC,
    required this.maxTemperatureC,
  });

  static const defaults = FlightThresholds(
    maxWindSpeedMs: 8,
    maxGustMs: 12,
    maxPrecipitationProbability: 35,
    minVisibilityKm: 3,
    minTemperatureC: -10,
    maxTemperatureC: 40,
  );

  final double maxWindSpeedMs;
  final double maxGustMs;
  final double maxPrecipitationProbability;
  final double minVisibilityKm;
  final double minTemperatureC;
  final double maxTemperatureC;

  FlightThresholds copyWith({
    double? maxWindSpeedMs,
    double? maxGustMs,
    double? maxPrecipitationProbability,
    double? minVisibilityKm,
    double? minTemperatureC,
    double? maxTemperatureC,
  }) {
    return FlightThresholds(
      maxWindSpeedMs: maxWindSpeedMs ?? this.maxWindSpeedMs,
      maxGustMs: maxGustMs ?? this.maxGustMs,
      maxPrecipitationProbability:
          maxPrecipitationProbability ?? this.maxPrecipitationProbability,
      minVisibilityKm: minVisibilityKm ?? this.minVisibilityKm,
      minTemperatureC: minTemperatureC ?? this.minTemperatureC,
      maxTemperatureC: maxTemperatureC ?? this.maxTemperatureC,
    );
  }
}
