import '../domain/caregiver.dart';
import '../domain/routine.dart';
import '../domain/handover_note.dart';
import '../domain/i_caregiving_repository.dart';

class CaregivingService {
  final ICaregivingRepository repository;

  CaregivingService(this.repository);

  int _counter = 0;

  String _newId() {
    return '${DateTime.now().microsecondsSinceEpoch}'
        '-${_counter++}';
  }

  Future<List<Caregiver>> getCaregivers(
    String patientId,
  ) {
    return repository.getCaregivers(patientId);
  }

  Future<void> addCaregiver({
    required String patientId,
    required String name,
    required String role,
  }) async {
    if (name.trim().isEmpty || role.trim().isEmpty) {
      throw ArgumentError('Name and role are required.');
    }

    final caregiver = Caregiver(
      id: _newId(),
      patientId: patientId,
      name: name.trim(),
      role: role.trim(),
    );

    await repository.addCaregiver(caregiver);
  }

  Future<List<Routine>> getRoutines(
    String patientId,
  ) {
    return repository.getRoutines(patientId);
  }

  Future<void> saveRoutine({
    Routine? existing,
    required String patientId,
    required String title,
    required String description,
    required DateTime scheduledAt,
    required String caregiverId,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Routine title is required.');
    }

    final caregivers = await getCaregivers(patientId);

    if (!caregivers.any((c) => c.id == caregiverId)) {
      throw ArgumentError('Select a valid caregiver.');
    }

    if (existing != null &&
        existing.patientId != patientId) {
      throw ArgumentError('Invalid patient.');
    }

    final routine = Routine(
      id: existing?.id ?? _newId(),
      patientId: patientId,
      title: title.trim(),
      description: description.trim(),
      scheduledAt: scheduledAt,
      caregiverId: caregiverId,
      completed: existing?.completed ?? false,
      completedAt: existing?.completedAt,
    );

    await repository.saveRoutine(routine);
  }

  Future<void> setRoutineCompleted(
    Routine routine,
    bool completed,
  ) async {
    await repository.saveRoutine(
      routine.withCompletion(completed),
    );
  }

  Future<void> deleteRoutine(Routine routine) {
    return repository.deleteRoutine(
      routine.patientId,
      routine.id,
    );
  }

  Future<List<HandoverNote>> getNotes(
    String patientId,
  ) {
    return repository.getNotes(patientId);
  }

  Future<void> addNote({
    required String patientId,
    required String caregiverId,
    required String message,
  }) async {
    if (message.trim().isEmpty) {
      throw ArgumentError('Note cannot be empty.');
    }

    final caregivers = await getCaregivers(patientId);

    if (!caregivers.any((c) => c.id == caregiverId)) {
      throw ArgumentError('Select a valid caregiver.');
    }

    await repository.addNote(
      HandoverNote(
        id: _newId(),
        patientId: patientId,
        caregiverId: caregiverId,
        message: message.trim(),
        createdAt: DateTime.now(),
      ),
    );
  }
}