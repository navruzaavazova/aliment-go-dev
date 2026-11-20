import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/repository_interfaces/intake_case_edit_repository.dart';

/// Конец анкеты готового дела (D84): один `PATCH /cases/{id}/facts` —
/// разница черновика с делом (`FactsPatchMapper.caseEdit`). До него
/// на сервере ничего не менялось — вышли из правки раньше, и дело прежнее.
/// Ошибки — как у патча: черновик правки остаётся, «Повторить» шлёт тот же
/// патч.
class SubmitCaseEditUseCase extends UseCase<void, SubmitCaseEditParams> {
  const SubmitCaseEditUseCase({required this._editRepository});

  final IntakeCaseEditRepository _editRepository;

  @override
  Future<void> makeRequest(SubmitCaseEditParams params) =>
      _editRepository.submit(
        caseId: params.caseId,
        baseline: params.baseline,
        draft: params.draft,
      );
}

class SubmitCaseEditParams extends Equatable {
  const SubmitCaseEditParams({
    required this.caseId,
    required this.baseline,
    required this.draft,
  });

  final String caseId;

  /// Дело, каким оно пришло на входе в правку (`CaseEditDraft.baseline`).
  final IntakeDraft baseline;

  /// Последний сохранённый черновик правки — из сессии анкеты.
  final IntakeDraft draft;

  @override
  List<Object?> get props => [caseId, baseline, draft];
}
