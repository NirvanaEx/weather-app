import '../model/flight_status.dart';
import '../model/flight_thresholds.dart';
import '../model/weather_forecast.dart';

class WeatherState {
  const WeatherState({
    required this.isLoading,
    required this.forecast,
    required this.errorMessage,
    required this.selectedPresetHeightM,
    required this.customHeightM,
    required this.useCustomHeight,
    required this.thresholds,
    required this.assessment,
    required this.usingCachedData,
  });

  factory WeatherState.initial() => const WeatherState(
        isLoading: false,
        forecast: null,
        errorMessage: null,
        selectedPresetHeightM: 80,
        customHeightM: 120,
        useCustomHeight: false,
        thresholds: FlightThresholds.defaults,
        assessment: null,
        usingCachedData: false,
      );

  final bool isLoading;
  final WeatherForecast? forecast;
  final String? errorMessage;
  final double selectedPresetHeightM;
  final double customHeightM;
  final bool useCustomHeight;
  final FlightThresholds thresholds;
  final FlightAssessment? assessment;
  final bool usingCachedData;

  double get selectedHeightM => useCustomHeight ? customHeightM : selectedPresetHeightM;

  WeatherState copyWith({
    bool? isLoading,
    WeatherForecast? forecast,
    bool clearForecast = false,
    String? errorMessage,
    bool clearError = false,
    double? selectedPresetHeightM,
    double? customHeightM,
    bool? useCustomHeight,
    FlightThresholds? thresholds,
    FlightAssessment? assessment,
    bool clearAssessment = false,
    bool? usingCachedData,
  }) {
    return WeatherState(
      isLoading: isLoading ?? this.isLoading,
      forecast: clearForecast ? null : (forecast ?? this.forecast),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedPresetHeightM:
          selectedPresetHeightM ?? this.selectedPresetHeightM,
      customHeightM: customHeightM ?? this.customHeightM,
      useCustomHeight: useCustomHeight ?? this.useCustomHeight,
      thresholds: thresholds ?? this.thresholds,
      assessment: clearAssessment ? null : (assessment ?? this.assessment),
      usingCachedData: usingCachedData ?? this.usingCachedData,
    );
  }
}
