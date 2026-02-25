import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/weather_constants.dart';
import '../core/utils/formatters.dart';
import '../model/flight_status.dart';
import '../model/flight_thresholds.dart';
import '../model/hourly_weather.dart';
import '../model/weather_forecast.dart';
import '../viewmodel/weather_controller.dart';
import '../viewmodel/weather_state.dart';

class WeatherScreen extends ConsumerWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(weatherControllerProvider);
    final controller = ref.read(weatherControllerProvider.notifier);
    final forecast = state.forecast;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AeroClime UAV'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Моя геолокация',
            onPressed: () => controller.refreshFromCurrentLocation(),
            icon: const Icon(Icons.my_location),
          ),
          IconButton(
            tooltip: 'Обновить',
            onPressed: () => controller.refreshCurrentSelection(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCoordinateDialog(context, controller),
        icon: const Icon(Icons.pin_drop),
        label: const Text('Координаты'),
      ),
      body: state.isLoading && forecast == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: controller.refreshCurrentSelection,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: <Widget>[
                  if (state.errorMessage != null)
                    _InfoBanner(message: state.errorMessage!),
                  if (forecast == null)
                    const _EmptyForecastView()
                  else ...<Widget>[
                    _LocationCard(
                      forecast: forecast,
                      cached: state.usingCachedData,
                    ),
                    const SizedBox(height: 12),
                    _StatusCard(state: state),
                    const SizedBox(height: 12),
                    _CurrentConditionsCard(state: state),
                    const SizedBox(height: 12),
                    _HeightSelector(state: state),
                    const SizedBox(height: 12),
                    _ThresholdCard(state: state),
                    const SizedBox(height: 12),
                    _HourlyForecastCard(state: state),
                  ],
                ],
              ),
            ),
    );
  }

  Future<void> _showCoordinateDialog(
    BuildContext context,
    WeatherController controller,
  ) async {
    final latController = TextEditingController();
    final lonController = TextEditingController();

    final apply = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Указать координаты'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: latController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Широта',
                  hintText: 'Например: 55.7558',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: lonController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Долгота',
                  hintText: 'Например: 37.6176',
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Применить'),
            ),
          ],
        );
      },
    );

    if (apply != true) {
      return;
    }

    if (!context.mounted) {
      return;
    }

    final latitude = double.tryParse(latController.text.replaceAll(',', '.'));
    final longitude = double.tryParse(lonController.text.replaceAll(',', '.'));

    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Неверный формат координат.')),
      );
      return;
    }

    await controller.refreshForCoordinates(
      latitude: latitude,
      longitude: longitude,
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF4D8),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            const Icon(Icons.info_outline, color: Color(0xFF734A00)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Color(0xFF734A00)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyForecastView extends StatelessWidget {
  const _EmptyForecastView();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          'Пока нет данных прогноза. Нажмите кнопку геолокации или введите координаты.',
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.forecast, required this.cached});

  final WeatherForecast forecast;
  final bool cached;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: const Color(0xFF0B1F3A),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Локация',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              '${forecast.latitude.toStringAsFixed(4)}, '
              '${forecast.longitude.toStringAsFixed(4)}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Часовой пояс: ${forecast.timezone}',
              style: const TextStyle(color: Colors.white70),
            ),
            Text(
              'Обновлено: ${formatDateTime(forecast.receivedAt)} '
              '${cached ? '(кэш)' : ''}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.state});

  final WeatherState state;

  @override
  Widget build(BuildContext context) {
    final assessment = state.assessment;
    if (assessment == null) {
      return const SizedBox.shrink();
    }

    final (color, textColor) = switch (assessment.status) {
      FlightStatus.good => (const Color(0xFFDCFCE7), const Color(0xFF166534)),
      FlightStatus.caution => (
          const Color(0xFFFEF3C7),
          const Color(0xFF854D0E)
        ),
      FlightStatus.notGood => (
          const Color(0xFFFEE2E2),
          const Color(0xFF991B1B)
        ),
    };

    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              assessment.status.label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            for (final reason in assessment.reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $reason',
                  style: TextStyle(color: textColor),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CurrentConditionsCard extends StatelessWidget {
  const _CurrentConditionsCard({required this.state});

  final WeatherState state;

  @override
  Widget build(BuildContext context) {
    final current = state.forecast!.current;
    final selectedHeight = state.selectedHeightM;
    final wind = current.windSpeedAt(selectedHeight);
    final direction = current.windDirectionAt(selectedHeight);
    final gust = current.windGustAt(selectedHeight);
    final temperatureAtHeight = current.temperatureAt(selectedHeight);

    final tiles = <_WeatherTileData>[
      _WeatherTileData(
        icon: Icons.air,
        title: 'Ветер',
        subtitle: '@ ${selectedHeight.toStringAsFixed(0)} м',
        value: '${formatWind(wind)} ${cardinalDirection(direction)}',
      ),
      _WeatherTileData(
        icon: Icons.sailing,
        title: 'Порывы',
        subtitle: '@ ${selectedHeight.toStringAsFixed(0)} м',
        value: formatWind(gust),
      ),
      _WeatherTileData(
        icon: Icons.thermostat,
        title: 'Температура',
        subtitle: '@ ${selectedHeight.toStringAsFixed(0)} м',
        value: '${temperatureAtHeight.toStringAsFixed(1)} C',
      ),
      _WeatherTileData(
        icon: Icons.water_drop,
        title: 'Осадки',
        subtitle: 'вероятность / мм',
        value:
            '${current.precipitationProbability.toStringAsFixed(0)}% / ${current.precipitationMm.toStringAsFixed(1)}',
      ),
      _WeatherTileData(
        icon: Icons.visibility,
        title: 'Видимость',
        subtitle: 'горизонтальная',
        value: '${current.visibilityKm.toStringAsFixed(1)} км',
      ),
      _WeatherTileData(
        icon: Icons.cloud,
        title: 'Облачность',
        subtitle: 'общая',
        value: '${current.cloudCover.toStringAsFixed(0)}%',
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Текущие условия',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            _WindCompass(
              directionDegrees: direction,
              windSpeed: wind,
              selectedHeight: selectedHeight,
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 360;
                final crossAxisCount = compact ? 1 : 2;
                final aspectRatio = compact ? 3.8 : 1.45;

                return GridView.builder(
                  itemCount: tiles.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: aspectRatio,
                  ),
                  itemBuilder: (context, index) {
                    return _WeatherTile(data: tiles[index]);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WeatherTileData {
  const _WeatherTileData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
}

class _WeatherTile extends StatelessWidget {
  const _WeatherTile({required this.data});

  final _WeatherTileData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFFF6F9FF), Color(0xFFEAF1FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFFD8E3FF)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(data.icon, size: 16, color: const Color(0xFF1D4ED8)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            data.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF64748B),
                ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                data.value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WindCompass extends StatelessWidget {
  const _WindCompass({
    required this.directionDegrees,
    required this.windSpeed,
    required this.selectedHeight,
  });

  final double directionDegrees;
  final double windSpeed;
  final double selectedHeight;

  @override
  Widget build(BuildContext context) {
    final angleText =
        '${directionDegrees.toStringAsFixed(0)}° ${cardinalDirection(directionDegrees)}';
    final isCompact = MediaQuery.sizeOf(context).width < 390;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFFF8FBFF), Color(0xFFEEF4FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFFDCE6F7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Направление ветра',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDEAFE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  angleText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _CompassDial(directionDegrees: directionDegrees),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Высота: ${selectedHeight.toStringAsFixed(0)} м',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Скорость: ${formatWind(windSpeed)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isCompact
                          ? 'Стрелка показывает, откуда дует ветер.'
                          : 'Ориентируйся на стрелку: она показывает направление, откуда дует ветер.',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompassDial extends StatelessWidget {
  const _CompassDial({required this.directionDegrees});

  final double directionDegrees;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: const Color(0xFFD1DDF0), width: 2),
            ),
          ),
          for (var i = 0; i < 8; i++)
            Transform.rotate(
              angle: (math.pi / 4) * i,
              child: Container(
                width: 2,
                height: 112,
                color: i.isEven
                    ? const Color(0x14CBD5E1)
                    : const Color(0x0DCBD5E1),
              ),
            ),
          const Positioned(
              top: 8, child: Text('С', style: TextStyle(fontSize: 12))),
          const Positioned(
              right: 10, child: Text('В', style: TextStyle(fontSize: 12))),
          const Positioned(
              bottom: 8, child: Text('Ю', style: TextStyle(fontSize: 12))),
          const Positioned(
              left: 10, child: Text('З', style: TextStyle(fontSize: 12))),
          Transform.rotate(
            angle: directionDegrees * math.pi / 180,
            child: const Icon(
              Icons.navigation_rounded,
              size: 44,
              color: Color(0xFF2563EB),
            ),
          ),
          Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF1D4ED8),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeightSelector extends ConsumerWidget {
  const _HeightSelector({required this.state});

  final WeatherState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(weatherControllerProvider.notifier);
    const minHeight = WeatherConstants.minCustomHeightMeters;
    const maxHeight = WeatherConstants.maxCustomHeightMeters;
    const step = WeatherConstants.customHeightStepMeters;
    final selectedHeight = state.selectedHeightM.clamp(minHeight, maxHeight);
    final divisions = ((maxHeight - minHeight) / step).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Высота полета',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Выбрано: ${selectedHeight.toStringAsFixed(0)} м',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (final height in WeatherConstants.presetHeightsMeters)
                  ChoiceChip(
                    label: Text('$height м'),
                    selected: selectedHeight.round() == height,
                    onSelected: (_) =>
                        controller.setPresetHeight(height.toDouble()),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF1D4ED8),
                thumbColor: const Color(0xFF1D4ED8),
                overlayColor: const Color(0x331D4ED8),
              ),
              child: Slider(
                value: selectedHeight,
                min: minHeight,
                max: maxHeight,
                divisions: divisions,
                label: '${selectedHeight.toStringAsFixed(0)} м',
                onChanged: controller.setHeightFromSlider,
              ),
            ),
            Text(
              'Ползунок: ${minHeight.toStringAsFixed(0)}-${maxHeight.toStringAsFixed(0)} м, '
              'шаг ${step.toStringAsFixed(0)} м',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF64748B),
                  ),
            ),
            if (state.forecast != null &&
                state.forecast!.current.isInterpolatedHeight(selectedHeight))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Значение ветра рассчитано интерполяцией между ближайшими уровнями модели.',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Осадки, видимость и облачность остаются общими почасовыми значениями модели.',
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThresholdCard extends ConsumerWidget {
  const _ThresholdCard({required this.state});

  final WeatherState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(weatherControllerProvider.notifier);
    final t = state.thresholds;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Пороги полета',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showThresholdDialog(context, controller, t),
                  icon: const Icon(Icons.tune),
                  label: const Text('Изменить'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Макс. ветер: ${t.maxWindSpeedMs.toStringAsFixed(1)} м/с'),
            Text('Макс. порывы: ${t.maxGustMs.toStringAsFixed(1)} м/с'),
            Text(
              'Макс. вероятность осадков: '
              '${t.maxPrecipitationProbability.toStringAsFixed(0)}%',
            ),
            Text('Мин. видимость: ${t.minVisibilityKm.toStringAsFixed(1)} км'),
            Text(
              'Диапазон температуры: '
              '${t.minTemperatureC.toStringAsFixed(0)}..'
              '${t.maxTemperatureC.toStringAsFixed(0)} C',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showThresholdDialog(
    BuildContext context,
    WeatherController controller,
    FlightThresholds initial,
  ) async {
    final maxWindController =
        TextEditingController(text: initial.maxWindSpeedMs.toStringAsFixed(1));
    final maxGustController =
        TextEditingController(text: initial.maxGustMs.toStringAsFixed(1));
    final maxPrecipController = TextEditingController(
      text: initial.maxPrecipitationProbability.toStringAsFixed(0),
    );
    final minVisibilityController =
        TextEditingController(text: initial.minVisibilityKm.toStringAsFixed(1));
    final minTempController =
        TextEditingController(text: initial.minTemperatureC.toStringAsFixed(0));
    final maxTempController =
        TextEditingController(text: initial.maxTemperatureC.toStringAsFixed(0));

    final apply = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Изменить пороги'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _ThresholdInput(
                  controller: maxWindController,
                  label: 'Макс. ветер (м/с)',
                ),
                _ThresholdInput(
                  controller: maxGustController,
                  label: 'Макс. порывы (м/с)',
                ),
                _ThresholdInput(
                  controller: maxPrecipController,
                  label: 'Макс. вероятность осадков (%)',
                ),
                _ThresholdInput(
                  controller: minVisibilityController,
                  label: 'Мин. видимость (км)',
                ),
                _ThresholdInput(
                  controller: minTempController,
                  label: 'Мин. температура (C)',
                ),
                _ThresholdInput(
                  controller: maxTempController,
                  label: 'Макс. температура (C)',
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    if (apply != true) {
      return;
    }

    if (!context.mounted) {
      return;
    }

    final maxWind = _parse(maxWindController.text);
    final maxGust = _parse(maxGustController.text);
    final maxPrecip = _parse(maxPrecipController.text);
    final minVisibility = _parse(minVisibilityController.text);
    final minTemp = _parse(minTempController.text);
    final maxTemp = _parse(maxTempController.text);

    if (<double?>[maxWind, maxGust, maxPrecip, minVisibility, minTemp, maxTemp]
        .contains(null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите корректные числа.')),
      );
      return;
    }

    controller.updateThresholds(
      initial.copyWith(
        maxWindSpeedMs: maxWind,
        maxGustMs: maxGust,
        maxPrecipitationProbability: maxPrecip,
        minVisibilityKm: minVisibility,
        minTemperatureC: minTemp,
        maxTemperatureC: maxTemp,
      ),
    );
  }

  double? _parse(String value) {
    return double.tryParse(value.replaceAll(',', '.'));
  }
}

class _ThresholdInput extends StatelessWidget {
  const _ThresholdInput({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: label,
        ),
      ),
    );
  }
}

class _HourlyForecastCard extends StatelessWidget {
  const _HourlyForecastCard({required this.state});

  final WeatherState state;

  @override
  Widget build(BuildContext context) {
    final height = state.selectedHeightM;
    final items = state.forecast!.hourly.take(24).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Прогноз на 24 часа @ ${height.toStringAsFixed(0)}м',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            _ForecastSummaryStrip(items: items, height: height),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth < 360 ? 3 : 4;
                const spacing = 8.0;
                final itemWidth =
                    (constraints.maxWidth - (crossAxisCount - 1) * spacing) /
                        crossAxisCount;
                const itemHeight = 74.0;

                return GridView.builder(
                  itemCount: items.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    childAspectRatio: itemWidth / itemHeight,
                  ),
                  itemBuilder: (context, index) {
                    return _ForecastHourTile(
                        item: items[index], height: height);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastSummaryStrip extends StatelessWidget {
  const _ForecastSummaryStrip({
    required this.items,
    required this.height,
  });

  final List<HourlyWeather> items;
  final double height;

  @override
  Widget build(BuildContext context) {
    final windValues = items.map((hour) => hour.windSpeedAt(height)).toList();
    final tempValues = items.map((hour) => hour.temperatureAt(height)).toList();
    final minWind = windValues.reduce(math.min);
    final maxWind = windValues.reduce(math.max);
    final minTemp = tempValues.reduce(math.min);
    final maxTemp = tempValues.reduce(math.max);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          _SummaryChip(
            label: 'Ветер min',
            value: '${minWind.toStringAsFixed(1)} м/с',
          ),
          _SummaryChip(
            label: 'Ветер max',
            value: '${maxWind.toStringAsFixed(1)} м/с',
          ),
          _SummaryChip(
            label: 'Темп. min',
            value: '${minTemp.toStringAsFixed(0)} C',
          ),
          _SummaryChip(
            label: 'Темп. max',
            value: '${maxTemp.toStringAsFixed(0)} C',
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF475569),
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _ForecastHourTile extends StatelessWidget {
  const _ForecastHourTile({required this.item, required this.height});

  final HourlyWeather item;
  final double height;

  @override
  Widget build(BuildContext context) {
    final wind = item.windSpeedAt(height);
    final temp = item.temperatureAt(height);
    final precip = item.precipitationProbability;
    final windFactor = (wind / 16).clamp(0, 1).toDouble();
    final precipFactor = (precip / 100).clamp(0, 1).toDouble();
    final blend =
        (windFactor * 0.8 + precipFactor * 0.2).clamp(0, 1).toDouble();

    final background = Color.lerp(
          const Color(0xFFF1F5F9),
          const Color(0xFFDBEAFE),
          blend,
        ) ??
        const Color(0xFFF1F5F9);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD7E3F4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            formatHour(item.time).split(' ').last,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
          Text(
            '${wind.toStringAsFixed(1)} м/с',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            '${temp.toStringAsFixed(0)} C  ·  ${precip.toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
          ),
        ],
      ),
    );
  }
}
