class HandoverNote {
  final String id;
  final String patientId;
  final String caregiverId;
  final String message;
  final DateTime createdAt;

  const HandoverNote({
    required this.id,
    required this.patientId,
    required this.caregiverId,
    required this.message,
    required this.createdAt,
  });
}