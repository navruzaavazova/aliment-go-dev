import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Черновик анкеты при входе в неё. Нет черновика — `null`: анкета
/// открывается на первом шаге пустой.
class ReadIntakeDraftUseCase extends UseCase<IntakeDraft?, EmptyUseCaseParams> {
  const ReadIntakeDraftUseCase({required this._draftRepository});

  final IntakeDraftRepository _draftRepository;

  @override
  Future<IntakeDraft?> makeRequest(EmptyUseCaseParams params) =>
      _draftRepository.read();
}
