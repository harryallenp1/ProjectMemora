
enum AlertType {
  missedRoutine,
  inactivity,
  anomaly,
}

enum AlertSeverity {
  low,
  medium,
  high,
}

class CareAlert {
  final String id;
  final String patientId;
  final String title;
  final String message;
  final AlertType type;
  final AlertSeverity severity;
  final DateTime createdAt;
  final String? routineId;
  final DateTime? acknowledgedAt;

  const CareAlert({
    required this.id,
    required this.patientId,
    required this.title,
    required this.message,
    required this.type,
    required this.severity,
    required this.createdAt,
    this.routineId,
    this.acknowledgedAt,
  });

  bool get acknowledged => acknowledgedAt != null;

  CareAlert acknowledge(DateTime time) {
    return CareAlert(
      id: id,
      patientId: patientId,
      title: title,
      message: message,
      type: type,
      severity: severity,
      createdAt: createdAt,
      routineId: routineId,
      acknowledgedAt: acknowledgedAt ?? time,
    );
  }
}
