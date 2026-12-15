
import '../caregiving/domain/routine.dart';

import 'application/wellbeing_service.dart';
import 'domain/i_wellbeing_repository.dart';
import 'infrastructure/in_memory_wellbeing_repository.dart';
import 'ui/wellbeing_view_model.dart';

class WellbeingModule {
  static WellbeingViewModel create({
    required String patientId,
    required Future<List<Routine>> Function()
        loadRoutines,
    IWellbeingRepository? repository,
  }) {
    final dataRepository =
        repository ?? InMemoryWellbeingRepository();

    final service = WellbeingService(
      dataRepository,
    );

    return WellbeingViewModel(
      service: service,
      patientId: patientId,
      loadRoutines: loadRoutines,
    );
  }
}
