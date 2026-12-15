
import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/activity_log.dart';
import '../domain/care_alert.dart';
import '../domain/i_wellbeing_repository.dart';

class FirestoreWellbeingRepository
    implements IWellbeingRepository {

  final FirebaseFirestore firestore;

  FirestoreWellbeingRepository(this.firestore);

  CollectionReference<Map<String, dynamic>> _collection(
    String patientId,
    String collectionName,
  ) {
    return firestore
        .collection('patients')
        .doc(patientId)
        .collection(collectionName);
  }

  // ACTIVITY HISTORY

  @override
  Future<List<ActivityLog>> getActivityLogs(
    String patientId,
  ) async {
    final snapshot = await _collection(
      patientId,
      'activityLogs',
    ).orderBy('recordedAt', descending: true).get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return ActivityLog(
        id: doc.id,
        patientId: patientId,
        routineId: data['routineId'] as String,
        title: data['title'] as String,
        recordedAt:
            (data['recordedAt'] as Timestamp)
                .toDate()
                .toLocal(),
      );
    }).toList();
  }

  @override
  Future<void> saveActivityLog(
    ActivityLog activityLog,
  ) async {
    await _collection(
      activityLog.patientId,
      'activityLogs',
    ).doc(activityLog.id).set({
      'patientId': activityLog.patientId,
      'routineId': activityLog.routineId,
      'title': activityLog.title,
      'recordedAt':
          Timestamp.fromDate(activityLog.recordedAt),
    });
  }

  @override
  Future<void> deleteActivityLog(
    String patientId,
    String activityId,
  ) async {
    await _collection(
      patientId,
      'activityLogs',
    ).doc(activityId).delete();
  }

  // WELL-BEING ALERTS

  @override
  Future<List<CareAlert>> getAlerts(
    String patientId,
  ) async {
    final snapshot = await _collection(
      patientId,
      'alerts',
    ).orderBy('createdAt', descending: true).get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return CareAlert(
        id: doc.id,
        patientId: patientId,
        title: data['title'] as String,
        message: data['message'] as String,
        type: AlertType.values.byName(
          data['type'] as String,
        ),
        severity: AlertSeverity.values.byName(
          data['severity'] as String,
        ),
        createdAt:
            (data['createdAt'] as Timestamp)
                .toDate()
                .toLocal(),
        routineId: data['routineId'] as String?,
        acknowledgedAt:
            (data['acknowledgedAt'] as Timestamp?)
                ?.toDate()
                .toLocal(),
      );
    }).toList();
  }

  @override
  Future<void> saveAlert(
    CareAlert alert,
  ) async {
    await _collection(
      alert.patientId,
      'alerts',
    ).doc(alert.id).set({
      'patientId': alert.patientId,
      'title': alert.title,
      'message': alert.message,
      'type': alert.type.name,
      'severity': alert.severity.name,
      'createdAt': Timestamp.fromDate(alert.createdAt),
      'routineId': alert.routineId,
      'acknowledgedAt': alert.acknowledgedAt == null
          ? null
          : Timestamp.fromDate(alert.acknowledgedAt!),
    });
  }
}
