import 'caregiver.dart';
import 'routine.dart';
import 'handover_note.dart';

abstract class ICaregivingRepository {
  Future<List<Caregiver>> getCaregivers(
    String patientId,
  );

  Future<void> addCaregiver(Caregiver caregiver);

  Future<List<Routine>> getRoutines(
    String patientId,
  );

  Future<void> saveRoutine(Routine routine);

  Future<void> deleteRoutine(
    String patientId,
    String routineId,
  );

  Future<List<HandoverNote>> getNotes(
    String patientId,
  );

  Future<void> addNote(HandoverNote note);
}