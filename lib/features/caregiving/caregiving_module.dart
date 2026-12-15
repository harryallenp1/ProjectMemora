
import 'application/caregiving_service.dart';
import 'domain/i_caregiving_repository.dart';
import 'infrastructure/in_memory_caregiving_repository.dart';
import 'ui/caregiving_view_model.dart';

class CaregivingModule {

  static Future<CaregivingViewModel> createViewModel({
    required String patientId,
    ICaregivingRepository? repository,
  }) async {

    final dataRepository =
        repository ?? InMemoryCaregivingRepository();

    final service = CaregivingService(
      dataRepository,
    );

    final viewModel = CaregivingViewModel(
      service: service,
      patientId: patientId,
    );

    try {
      await viewModel.load();
      return viewModel;
    } catch (_) {
      viewModel.dispose();
      rethrow;
    }
  }
}
