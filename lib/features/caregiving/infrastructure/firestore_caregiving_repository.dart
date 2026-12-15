
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/caregiver.dart';
import '../domain/routine.dart';
import '../domain/handover_note.dart';
import '../domain/i_caregiving_repository.dart';

class FirestoreCaregivingRepository
    implements ICaregivingRepository {

  final FirebaseFirestore firestore;

  FirestoreCaregivingRepository(this.firestore);

  CollectionReference<Map<String, dynamic>> _collection(
    String patientId,
    String collectionName,
  ) {
    return firestore
        .collection('patients')
        .doc(patientId)
        .collection(collectionName);
  }

  // CAREGIVERS

  @override
  Future<List<Caregiver>> getCaregivers(
    String patientId,
  ) async {
    final snapshot = await _collection(
      patientId,
      'caregivers',
    ).orderBy('name').get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return Caregiver(
        id: doc.id,
        patientId: patientId,
        name: data['name'] as String,
        role: data['role'] as String,
      );
    }).toList();
  }

  @override
  Future<void> addCaregiver(
    Caregiver caregiver,
  ) async {
    await _collection(
      caregiver.patientId,
      'caregivers',
    ).doc(caregiver.id).set({
      'patientId': caregiver.patientId,
      'name': caregiver.name,
      'role': caregiver.role,
    });
  }

  // DAILY ROUTINES

  @override
  Future<List<Routine>> getRoutines(
    String patientId,
  ) async {
    final snapshot = await _collection(
      patientId,
      'routines',
    ).orderBy('scheduledAt').get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return Routine(
        id: doc.id,
        patientId: patientId,
        title: data['title'] as String,
        description: data['description'] as String,
        scheduledAt:
            (data['scheduledAt'] as Timestamp)
                .toDate()
                .toLocal(),
        caregiverId: data['caregiverId'] as String,
        completed: data['completed'] as bool? ?? false,
        completedAt:
            (data['completedAt'] as Timestamp?)
                ?.toDate()
                .toLocal(),
      );
    }).toList();
  }

  @override
  Future<void> saveRoutine(
    Routine routine,
  ) async {
    await _collection(
      routine.patientId,
      'routines',
    ).doc(routine.id).set({
      'patientId': routine.patientId,
      'title': routine.title,
      'description': routine.description,
      'scheduledAt':
          Timestamp.fromDate(routine.scheduledAt),
      'caregiverId': routine.caregiverId,
      'completed': routine.completed,
      'completedAt': routine.completedAt == null
          ? null
          : Timestamp.fromDate(routine.completedAt!),
    });
  }

  @override
  Future<void> deleteRoutine(
    String patientId,
    String routineId,
  ) async {
    await _collection(
      patientId,
      'routines',
    ).doc(routineId).delete();
  }

  // SHIFT HANDOVER NOTES

  @override
  Future<List<HandoverNote>> getNotes(
    String patientId,
  ) async {
    final snapshot = await _collection(
      patientId,
      'handoverNotes',
    ).orderBy('createdAt', descending: true).get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return HandoverNote(
        id: doc.id,
        patientId: patientId,
        caregiverId: data['caregiverId'] as String,
        message: data['message'] as String,
        createdAt:
            (data['createdAt'] as Timestamp)
                .toDate()
                .toLocal(),
      );
    }).toList();
  }

  @override
  Future<void> addNote(
    HandoverNote note,
  ) async {
    await _collection(
      note.patientId,
      'handoverNotes',
    ).doc(note.id).set({
      'patientId': note.patientId,
      'caregiverId': note.caregiverId,
      'message': note.message,
      'createdAt': Timestamp.fromDate(note.createdAt),
    });
  }
}
