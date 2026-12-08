import '../domain/caregiver.dart';
import '../domain/routine.dart';
import '../domain/handover_note.dart';
import '../domain/i_caregiving_repository.dart';

class InMemoryCaregivingRepository
    implements ICaregivingRepository {

  final List<Caregiver> _caregivers = [];
  final List<Routine> _routines = [];
  final List<HandoverNote> _notes = [];

  @override
  Future<List<Caregiver>> getCaregivers(
    String patientId,
  ) async {
    return _caregivers
        .where((c) => c.patientId == patientId)
        .toList();
  }

  @override
  Future<void> addCaregiver(Caregiver caregiver) async {
    _caregivers.add(caregiver);
  }

  @override
  Future<List<Routine>> getRoutines(
    String patientId,
  ) async {
    final routines = _routines
        .where((r) => r.patientId == patientId)
        .toList();

    routines.sort(
      (a, b) => a.scheduledAt.compareTo(b.scheduledAt),
    );

    return routines;
  }

  @override
  Future<void> saveRoutine(Routine routine) async {
    final index = _routines.indexWhere(
      (r) => r.id == routine.id &&
          r.patientId == routine.patientId,
    );

    if (index == -1) {
      _routines.add(routine);
    } else {
      _routines[index] = routine;
    }
  }

  @override
  Future<void> deleteRoutine(
    String patientId,
    String routineId,
  ) async {
    _routines.removeWhere(
      (r) => r.id == routineId &&
          r.patientId == patientId,
    );
  }

  @override
  Future<List<HandoverNote>> getNotes(
    String patientId,
  ) async {
    final notes = _notes
        .where((n) => n.patientId == patientId)
        .toList();

    notes.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return notes;
  }

  @override
  Future<void> addNote(HandoverNote note) async {
    _notes.add(note);
  }
}
