import 'package:core_contracts/core_contracts.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';

/// Черновик S5 дела — `null`, если его нет или он не прочитался.
class ReadSituationDraftUseCase extends UseCase<SituationDraft?, String> {
  const ReadSituationDraftUseCase({required this._repository});

  final SituationDraftRepository _repository;

  @override
  Future<SituationDraft?> makeRequest(String caseId) =>
      _repository.read(caseId);
}
