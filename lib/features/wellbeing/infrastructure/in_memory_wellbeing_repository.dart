
import '../domain/activity_log.dart';
import '../domain/care_alert.dart';
import '../domain/i_wellbeing_repository.dart';

class InMemoryWellbeingRepository
    implements IWellbeingRepository {

  final List<ActivityLog> _activityLogs = [];
  final List<CareAlert> _alerts = [];

  @override
  Future<List<ActivityLog>> getActivityLogs(
    String patientId,
  ) async {
    final logs = _activityLogs
        .where((log) => log.patientId == patientId)
        .toList();

    logs.sort(
      (a, b) => b.recordedAt.compareTo(a.recordedAt),
    );

    return logs;
  }

  @override
  Future<void> saveActivityLog(
    ActivityLog activityLog,
  ) async {
    final index = _activityLogs.indexWhere(
      (log) =>
          log.id == activityLog.id &&
          log.patientId == activityLog.patientId,
    );

    if (index == -1) {
      _activityLogs.add(activityLog);
    } else {
      _activityLogs[index] = activityLog;
    }
  }

  @override
  Future<void> deleteActivityLog(
    String patientId,
    String activityId,
  ) async {
    _activityLogs.removeWhere(
      (log) =>
          log.id == activityId &&
          log.patientId == patientId,
    );
  }

  @override
  Future<List<CareAlert>> getAlerts(
    String patientId,
  ) async {
    final alerts = _alerts
        .where((alert) => alert.patientId == patientId)
        .toList();

    alerts.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return alerts;
  }

  @override
  Future<void> saveAlert(CareAlert alert) async {
    final index = _alerts.indexWhere(
      (existingAlert) =>
          existingAlert.id == alert.id &&
          existingAlert.patientId == alert.patientId,
    );

    if (index == -1) {
      _alerts.add(alert);
    } else {
      _alerts[index] = alert;
    }
  }
}
