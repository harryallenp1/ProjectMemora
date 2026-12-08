import 'application/caregiving_service.dart';
import 'infrastructure/in_memory_caregiving_repository.dart';
import 'ui/caregiving_view_model.dart';

class CaregivingModule {
  static Future<CaregivingViewModel> createViewModel({
    required String patientId,
  }) async {
    final repository =
        InMemoryCaregivingRepository();

    final service = CaregivingService(repository);

    final viewModel = CaregivingViewModel(
      service: service,
      patientId: patientId,
    );

    await viewModel.load();

    return viewModel;
  }
}