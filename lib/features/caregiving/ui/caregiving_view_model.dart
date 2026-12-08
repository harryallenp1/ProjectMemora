import 'package:flutter/foundation.dart';

import '../domain/caregiver.dart';
import '../domain/routine.dart';
import '../domain/handover_note.dart';
import '../application/caregiving_service.dart';

class CaregivingViewModel extends ChangeNotifier {
  final CaregivingService service;
  final String patientId;

  CaregivingViewModel({
    required this.service,
    required this.patientId,
  });

  List<Caregiver> caregivers = [];
  List<Routine> routines = [];
  List<HandoverNote> notes = [];

  List<Routine> get todayRoutines {
    final now = DateTime.now();

    return routines.where((routine) {
      final date = routine.scheduledAt;

      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).toList();
  }

  int get completedCount {
    return todayRoutines
        .where((routine) => routine.completed)
        .length;
  }

  double get progress {
    if (todayRoutines.isEmpty) return 0;

    return completedCount / todayRoutines.length;
  }

  String caregiverName(String id) {
    for (final caregiver in caregivers) {
      if (caregiver.id == id) {
        return caregiver.name;
      }
    }

    return 'Unknown caregiver';
  }

  Future<void> load() async {
    caregivers = await service.getCaregivers(patientId);
    routines = await service.getRoutines(patientId);
    notes = await service.getNotes(patientId);

    notifyListeners();
  }

  Future<void> addCaregiver(
    String name,
    String role,
  ) async {
    await service.addCaregiver(
      patientId: patientId,
      name: name,
      role: role,
    );

    await load();
  }

  Future<void> saveRoutine({
    Routine? existing,
    required String title,
    required String description,
    required DateTime scheduledAt,
    required String caregiverId,
  }) async {
    await service.saveRoutine(
      existing: existing,
      patientId: patientId,
      title: title,
      description: description,
      scheduledAt: scheduledAt,
      caregiverId: caregiverId,
    );

    await load();
  }

  Future<void> toggleRoutine(
    Routine routine,
    bool completed,
  ) async {
    await service.setRoutineCompleted(
      routine,
      completed,
    );

    await load();
  }

  Future<void> deleteRoutine(Routine routine) async {
    await service.deleteRoutine(routine);
    await load();
  }

  Future<void> addNote(
    String caregiverId,
    String message,
  ) async {
    await service.addNote(
      patientId: patientId,
      caregiverId: caregiverId,
      message: message,
    );

    await load();
  }
}