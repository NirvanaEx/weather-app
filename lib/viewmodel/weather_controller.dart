import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../core/constants/weather_constants.dart';
import '../model/flight_thresholds.dart';
import '../services/flight_assessor.dart';
import '../services/open_meteo_api_client.dart';
import '../services/weather_local_cache.dart';
import '../services/weather_repository.dart';
import 'weather_state.dart';

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );
});

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  final client = OpenMeteoApiClient(ref.watch(dioProvider));
  return WeatherRepository(apiClient: client, localCache: WeatherLocalCache());
});

final weatherControllerProvider =
    StateNotifierProvider<WeatherController, WeatherState>((ref) {
  final controller = WeatherController(ref.watch(weatherRepositoryProvider));
  controller.initialize();
  return controller;
});

class WeatherController extends StateNotifier<WeatherState> {
  WeatherController(this._repository)
      : _assessor = const FlightAssessor(),
        super(WeatherState.initial());

  final WeatherRepository _repository;
  final FlightAssessor _assessor;

  Future<void> initialize() async {
    if (state.forecast != null || state.isLoading) {
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    final cached = await _repository.readCachedForecast();
    if (cached != null) {
      state = state.copyWith(
        forecast: cached,
        usingCachedData: true,
      );
      _reassess();
    }

    await refreshFromCurrentLocation(showLoading: false);
  }

  Future<void> refreshFromCurrentLocation({bool showLoading = true}) async {
    if (showLoading) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final position = await _resolveLocation();
    await refreshForCoordinates(
      latitude: position.latitude,
      longitude: position.longitude,
      showLoading: false,
      fallbackMessage: position.isFallback
          ? 'Используется локация по умолчанию (Нью-Йорк), потому что GPS недоступен.'
          : null,
    );
  }

  Future<void> refreshForCoordinates({
    required double latitude,
    required double longitude,
    bool showLoading = true,
    String? fallbackMessage,
  }) async {
    if (showLoading) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    try {
      final forecast = await _repository.fetchForecast(
        latitude: latitude,
        longitude: longitude,
      );

      state = state.copyWith(
        isLoading: false,
        forecast: forecast,
        clearError: true,
        usingCachedData: false,
        errorMessage: fallbackMessage,
      );
      _reassess();
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Не удалось получить данные погоды. Показаны последние кэшированные данные (если есть).',
      );
    }
  }

  Future<void> refreshCurrentSelection() async {
    final forecast = state.forecast;
    if (forecast == null) {
      return refreshFromCurrentLocation();
    }

    await refreshForCoordinates(
      latitude: forecast.latitude,
      longitude: forecast.longitude,
    );
  }

  void setPresetHeight(double heightM) {
    state = state.copyWith(
      selectedPresetHeightM: heightM,
      useCustomHeight: false,
    );
    _reassess();
  }

  void setUseCustomHeight(bool value) {
    state = state.copyWith(useCustomHeight: value);
    _reassess();
  }

  void setCustomHeightFromText(String raw) {
    final parsed = double.tryParse(raw.replaceAll(',', '.'));
    if (parsed == null) {
      return;
    }

    final clamped = parsed.clamp(
      WeatherConstants.minCustomHeightMeters,
      WeatherConstants.maxCustomHeightMeters,
    );

    state = state.copyWith(
      customHeightM: clamped.toDouble(),
      useCustomHeight: true,
    );
    _reassess();
  }

  void setHeightFromSlider(double rawHeightM) {
    final clamped = rawHeightM
        .clamp(
          WeatherConstants.minCustomHeightMeters,
          WeatherConstants.maxCustomHeightMeters,
        )
        .toDouble();

    const step = WeatherConstants.customHeightStepMeters;
    final stepped = (clamped / step).round() * step;

    state = state.copyWith(
      customHeightM: stepped.toDouble(),
      useCustomHeight: true,
    );
    _reassess();
  }

  void updateThresholds(FlightThresholds thresholds) {
    state = state.copyWith(thresholds: thresholds);
    _reassess();
  }

  void _reassess() {
    final forecast = state.forecast;
    if (forecast == null || forecast.hourly.isEmpty) {
      state = state.copyWith(clearAssessment: true);
      return;
    }

    final assessment = _assessor.assess(
      hour: forecast.current,
      selectedHeightMeters: state.selectedHeightM,
      thresholds: state.thresholds,
    );

    state = state.copyWith(assessment: assessment);
  }

  Future<_ResolvedLocation> _resolveLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const _ResolvedLocation.fallback();
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const _ResolvedLocation.fallback();
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );

      return _ResolvedLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        isFallback: false,
      );
    } catch (_) {
      return const _ResolvedLocation.fallback();
    }
  }
}

class _ResolvedLocation {
  const _ResolvedLocation({
    required this.latitude,
    required this.longitude,
    required this.isFallback,
  });

  const _ResolvedLocation.fallback()
      : latitude = WeatherConstants.defaultLatitude,
        longitude = WeatherConstants.defaultLongitude,
        isFallback = true;

  final double latitude;
  final double longitude;
  final bool isFallback;
}
