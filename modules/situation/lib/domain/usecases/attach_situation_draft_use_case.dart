import 'package:core_contracts/core_contracts.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';

/// Дело из анкеты создано — черновик S5, набранный без дела, переходит
/// к делу `caseId` (D51). Сбой — в лог репозитория, экран работает дальше:
/// ввод у него в памяти.
class AttachSituationDraftUseCase extends UseCase<void, String> {
  const AttachSituationDraftUseCase({required this._repository});

  final SituationDraftRepository _repository;

  @override
  Future<void> makeRequest(String caseId) =>
      _repository.rebind(from: SituationDraftRepository.pendingKey, to: caseId);
}
