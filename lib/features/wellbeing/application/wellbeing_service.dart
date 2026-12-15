
import '../../caregiving/domain/routine.dart';

import '../domain/activity_log.dart';
import '../domain/care_alert.dart';
import '../domain/i_wellbeing_repository.dart';

class WellbeingService {
  final IWellbeingRepository repository;

  final Duration routineGracePeriod;
  final Duration inactivityThreshold;

  WellbeingService(
    this.repository, {
    this.routineGracePeriod = const Duration(minutes: 30),
    this.inactivityThreshold = const Duration(hours: 6),
  });

  Future<List<ActivityLog>> getActivityLogs(
    String patientId,
  ) {
    return repository.getActivityLogs(patientId);
  }

  Future<List<CareAlert>> getAlerts(
    String patientId,
  ) {
    return repository.getAlerts(patientId);
  }

  bool _isSameDay(DateTime first, DateTime second) {
    final a = first.toLocal();
    final b = second.toLocal();

    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  Future<void> refreshMonitoring(
    String patientId,
    List<Routine> routines, {
    DateTime? now,
  }) async {
    final currentTime = now ?? DateTime.now();

    final patientRoutines = routines
        .where((routine) => routine.patientId == patientId)
        .toList();

    final existingAlerts =
        await repository.getAlerts(patientId);

    final existingAlertIds = existingAlerts
        .map((alert) => alert.id)
        .toSet();

    bool hasOverdueRoutineToday = false;

    for (final routine in patientRoutines) {
      final activityId = 'activity_${routine.id}';
      final completionTime = routine.completedAt;

      // Synchronize completed routines with activity history.
      if (routine.completed && completionTime != null) {
        await repository.saveActivityLog(
          ActivityLog(
            id: activityId,
            patientId: patientId,
            routineId: routine.id,
            title: routine.title,
            recordedAt: completionTime,
          ),
        );
      } else {
        // Remove the completion record if a routine is reopened.
        await repository.deleteActivityLog(
          patientId,
          activityId,
        );
      }

      // Check today's incomplete routines.
      final deadline = routine.scheduledAt.add(
        routineGracePeriod,
      );

      final isOverdue =
          !routine.completed &&
          _isSameDay(routine.scheduledAt, currentTime) &&
          currentTime.isAfter(deadline);

      if (isOverdue) {
        hasOverdueRoutineToday = true;

        final alertId =
            'missed_${routine.id}_${routine.scheduledAt.millisecondsSinceEpoch}';

        if (!existingAlertIds.contains(alertId)) {
          await repository.saveAlert(
            CareAlert(
              id: alertId,
              patientId: patientId,
              title: 'Missed routine',
              message:
                  '${routine.title} has not been marked complete.',
              type: AlertType.missedRoutine,
              severity: AlertSeverity.medium,
              createdAt: currentTime,
              routineId: routine.id,
            ),
          );

          existingAlertIds.add(alertId);
        }
      }
    }

    // Check for extended gaps in recorded activity.
    final activityLogs =
        await repository.getActivityLogs(patientId);

    final validLogs = activityLogs
        .where(
          (log) => !log.recordedAt.isAfter(currentTime),
        )
        .toList();

    if (validLogs.isNotEmpty && hasOverdueRoutineToday) {
      final lastActivity = validLogs.first;

      final timeSinceLastActivity =
          currentTime.difference(lastActivity.recordedAt);

      if (timeSinceLastActivity >= inactivityThreshold) {
        final alertId =
            'inactivity_${lastActivity.id}_${lastActivity.recordedAt.millisecondsSinceEpoch}';

        if (!existingAlertIds.contains(alertId)) {
          await repository.saveAlert(
            CareAlert(
              id: alertId,
              patientId: patientId,
              title: 'No recent activity recorded',
              message:
                  'No activity has been recorded for '
                  '${timeSinceLastActivity.inHours} hours. '
                  'Caregiver review is recommended.',
              type: AlertType.inactivity,
              severity: AlertSeverity.medium,
              createdAt: currentTime,
            ),
          );
        }
      }
    }
  }

  Future<void> acknowledgeAlert(
    String patientId,
    String alertId,
  ) async {
    final alerts = await repository.getAlerts(patientId);

    for (final alert in alerts) {
      if (alert.id == alertId && !alert.acknowledged) {
        await repository.saveAlert(
          alert.acknowledge(DateTime.now()),
        );
        return;
      }
    }
  }
}
