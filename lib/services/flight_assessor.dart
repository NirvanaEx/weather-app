import '../model/flight_status.dart';
import '../model/flight_thresholds.dart';
import '../model/hourly_weather.dart';

class FlightAssessor {
  const FlightAssessor();

  FlightAssessment assess({
    required HourlyWeather hour,
    required double selectedHeightMeters,
    required FlightThresholds thresholds,
  }) {
    final reasons = <String>[];
    final caution = <String>[];

    final wind = hour.windSpeedAt(selectedHeightMeters);
    final gust = hour.windGustAt(selectedHeightMeters);
    final visibilityKm = hour.visibilityKm;
    final precipitationProbability = hour.precipitationProbability;
    final temperature = hour.temperatureAt(selectedHeightMeters);

    if (wind > thresholds.maxWindSpeedMs) {
      reasons.add(
        'Ветер ${wind.toStringAsFixed(1)} м/с выше лимита '
        '${thresholds.maxWindSpeedMs.toStringAsFixed(1)} м/с.',
      );
    } else if (wind > thresholds.maxWindSpeedMs * 0.85) {
      caution.add('Ветер близок к максимальному порогу.');
    }

    if (gust > thresholds.maxGustMs) {
      reasons.add(
        'Порывы ${gust.toStringAsFixed(1)} м/с выше лимита '
        '${thresholds.maxGustMs.toStringAsFixed(1)} м/с.',
      );
    } else if (gust > thresholds.maxGustMs * 0.85) {
      caution.add('Порывы близки к максимальному порогу.');
    }

    if (precipitationProbability > thresholds.maxPrecipitationProbability) {
      reasons.add(
        'Вероятность осадков ${precipitationProbability.toStringAsFixed(0)}% '
        'выше лимита ${thresholds.maxPrecipitationProbability.toStringAsFixed(0)}%.',
      );
    } else if (precipitationProbability >
        thresholds.maxPrecipitationProbability * 0.85) {
      caution.add('Вероятность осадков близка к лимиту.');
    }

    if (visibilityKm < thresholds.minVisibilityKm) {
      reasons.add(
        'Видимость ${visibilityKm.toStringAsFixed(1)} км ниже '
        '${thresholds.minVisibilityKm.toStringAsFixed(1)} км.',
      );
    } else if (visibilityKm < thresholds.minVisibilityKm * 1.15) {
      caution.add('Видимость близка к минимальному порогу.');
    }

    if (temperature < thresholds.minTemperatureC ||
        temperature > thresholds.maxTemperatureC) {
      reasons.add(
        'Температура ${temperature.toStringAsFixed(1)} C вне диапазона '
        '(${thresholds.minTemperatureC.toStringAsFixed(0)}..'
        '${thresholds.maxTemperatureC.toStringAsFixed(0)} C).',
      );
    } else if ((temperature - thresholds.minTemperatureC).abs() < 2 ||
        (thresholds.maxTemperatureC - temperature).abs() < 2) {
      caution.add('Температура близка к одному из лимитов.');
    }

    if (reasons.isNotEmpty) {
      return FlightAssessment(status: FlightStatus.notGood, reasons: reasons);
    }

    if (caution.isNotEmpty) {
      return FlightAssessment(status: FlightStatus.caution, reasons: caution);
    }

    return const FlightAssessment(
      status: FlightStatus.good,
      reasons: <String>['Условия в пределах заданных порогов.'],
    );
  }
}
