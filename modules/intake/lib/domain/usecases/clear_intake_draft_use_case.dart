import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Стереть черновик анкеты: выход из аккаунта, удаление дела, дело удалено
/// с другого устройства.
class ClearIntakeDraftUseCase extends UseCase<void, EmptyUseCaseParams> {
  const ClearIntakeDraftUseCase({required this._draftRepository});

  final IntakeDraftRepository _draftRepository;

  @override
  Future<void> makeRequest(EmptyUseCaseParams params) =>
      _draftRepository.clear();
}
