import 'package:intl/intl.dart';

String formatHour(DateTime value) => DateFormat('dd.MM HH:mm').format(value);

String formatDateTime(DateTime value) => DateFormat('dd.MM.yyyy HH:mm').format(value);

String formatWind(double metersPerSecond) {
  final kmh = metersPerSecond * 3.6;
  return '${metersPerSecond.toStringAsFixed(1)} м/с (${kmh.toStringAsFixed(0)} км/ч)';
}

String cardinalDirection(double degrees) {
  const labels = <String>['С', 'СВ', 'В', 'ЮВ', 'Ю', 'ЮЗ', 'З', 'СЗ'];
  final normalized = ((degrees % 360) + 360) % 360;
  final index = ((normalized / 45).round()) % labels.length;
  return labels[index];
}
