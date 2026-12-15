
import 'activity_log.dart';
import 'care_alert.dart';

abstract class IWellbeingRepository {
  Future<List<ActivityLog>> getActivityLogs(
    String patientId,
  );

  Future<void> saveActivityLog(
    ActivityLog activityLog,
  );

  Future<void> deleteActivityLog(
    String patientId,
    String activityId,
  );

  Future<List<CareAlert>> getAlerts(
    String patientId,
  );

  Future<void> saveAlert(
    CareAlert alert,
  );
}
