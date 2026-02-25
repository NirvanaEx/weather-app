enum FlightStatus {
  good,
  caution,
  notGood,
}

extension FlightStatusLabel on FlightStatus {
  String get label {
    switch (this) {
      case FlightStatus.good:
        return 'Лететь можно';
      case FlightStatus.caution:
        return 'Лететь с осторожностью';
      case FlightStatus.notGood:
        return 'Лететь нельзя';
    }
  }
}

class FlightAssessment {
  const FlightAssessment({required this.status, required this.reasons});

  final FlightStatus status;
  final List<String> reasons;
}
