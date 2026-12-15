
class ActivityLog {
  final String id;
  final String patientId;
  final String routineId;
  final String title;
  final DateTime recordedAt;

  const ActivityLog({
    required this.id,
    required this.patientId,
    required this.routineId,
    required this.title,
    required this.recordedAt,
  });
}
