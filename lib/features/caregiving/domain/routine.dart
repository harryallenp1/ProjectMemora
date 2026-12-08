class Routine {
  final String id;
  final String patientId;
  final String title;
  final String description;
  final DateTime scheduledAt;
  final String caregiverId;
  final bool completed;
  final DateTime? completedAt;

  const Routine({
    required this.id,
    required this.patientId,
    required this.title,
    required this.description,
    required this.scheduledAt,
    required this.caregiverId,
    this.completed = false,
    this.completedAt,
  });

  Routine withCompletion(bool value) {
    return Routine(
      id: id,
      patientId: patientId,
      title: title,
      description: description,
      scheduledAt: scheduledAt,
      caregiverId: caregiverId,
      completed: value,
      completedAt: value ? DateTime.now() : null,
    );
  }
}