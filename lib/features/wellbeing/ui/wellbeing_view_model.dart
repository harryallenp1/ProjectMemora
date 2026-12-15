
import 'package:flutter/foundation.dart';

import '../../caregiving/domain/routine.dart';
import '../application/wellbeing_service.dart';
import '../domain/activity_log.dart';
import '../domain/care_alert.dart';

class WellbeingViewModel extends ChangeNotifier {
  final WellbeingService service;
  final String patientId;
  final Future<List<Routine>> Function() loadRoutines;

  List<Routine> _routines = [];
  List<ActivityLog> _activityLogs = [];
  List<CareAlert> _alerts = [];

  DateTime _now = DateTime.now();

  bool isLoading = false;
  String? errorMessage;
  bool _disposed = false;

  WellbeingViewModel({
    required this.service,
    required this.patientId,
    required this.loadRoutines,
  });

  List<ActivityLog> get activityLogs =>
      List.unmodifiable(_activityLogs);

  List<CareAlert> get alerts =>
      List.unmodifiable(_alerts);

  bool _isSameDay(DateTime first, DateTime second) {
    final a = first.toLocal();
    final b = second.toLocal();

    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  List<Routine> get todayRoutines {
    return _routines.where((routine) {
      return routine.patientId == patientId &&
          _isSameDay(routine.scheduledAt, _now);
    }).toList();
  }

  int get totalRoutines => todayRoutines.length;

  int get completedRoutines {
    return todayRoutines
        .where((routine) => routine.completed)
        .length;
  }

  int get missedRoutines {
    return todayRoutines.where((routine) {
      final deadline = routine.scheduledAt.add(
        service.routineGracePeriod,
      );

      return !routine.completed &&
          _now.isAfter(deadline);
    }).length;
  }

  double get completionRate {
    if (totalRoutines == 0) return 0;

    return completedRoutines / totalRoutines;
  }

  int get pendingAlerts {
    return _alerts
        .where((alert) => !alert.acknowledged)
        .length;
  }

  List<DateTime> get lastSevenDays {
    final today = _now.toLocal();

    return List.generate(7, (index) {
      return DateTime(
        today.year,
        today.month,
        today.day - (6 - index),
      );
    });
  }

  List<int> get weeklyActivity {
    return lastSevenDays.map((day) {
      return _activityLogs.where((log) {
        return _isSameDay(log.recordedAt, day);
      }).length;
    }).toList();
  }

  void _updateUI() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    if (isLoading || _disposed) return;

    isLoading = true;
    errorMessage = null;
    _updateUI();

    try {
      final routines = await loadRoutines();
      final currentTime = DateTime.now();

      await service.refreshMonitoring(
        patientId,
        routines,
        now: currentTime,
      );

      final logs =
          await service.getActivityLogs(patientId);

      final alerts =
          await service.getAlerts(patientId);

      _routines = routines;
      _activityLogs = logs;
      _alerts = alerts;
      _now = currentTime;
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      _updateUI();
    }
  }

  Future<void> acknowledgeAlert(String alertId) async {
    if (isLoading || _disposed) return;

    isLoading = true;
    errorMessage = null;
    _updateUI();

    try {
      await service.acknowledgeAlert(
        patientId,
        alertId,
      );

      _alerts = await service.getAlerts(patientId);
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      _updateUI();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
