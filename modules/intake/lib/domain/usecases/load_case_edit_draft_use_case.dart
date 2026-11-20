import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/case_edit_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/repository_interfaces/intake_case_edit_repository.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Вход в анкету готового дела (D84): дело с сервера → черновик правки.
///
/// Статус производства — сразу новый ([LoadCaseEditDraftParams.status]),
/// скрытое им прячется в черновике (`EnforcementDraft.withStatus`): при
/// «Не возбуждено» — поля окончания и производства; ответ о листе пустой.
/// На сервере из них стираются только поля окончания — патч правки шлёт
/// разницу с делом, а скрытое статусом и ответом о листе не шлёт вовсе
/// (`FactsPatchMapper.caseEdit`). Выбрать на шаге 1 можно только этот
/// статус (`IntakeCaseEdit.statuses`). Дети, S4.6 и подачи патч правки не шлёт
/// никогда. Анкета открывается на шаге 1, пройденных шагов нет: человек
/// проходит маршрут заново, с заполненными полями. Черновик ложится
/// в хранилище правки (в памяти скоупа), дело как пришло — в
/// [CaseEditDraft.baseline] для патча.
class LoadCaseEditDraftUseCase
    extends UseCase<CaseEditDraft, LoadCaseEditDraftParams> {
  const LoadCaseEditDraftUseCase({
    required this._editRepository,
    required this._draftRepository,
  });

  final IntakeCaseEditRepository _editRepository;
  final IntakeDraftRepository _draftRepository;

  @override
  Future<CaseEditDraft> makeRequest(LoadCaseEditDraftParams params) async {
    final loaded = await _editRepository.load(params.caseId);
    final draft = loaded.copyWith(
      step: IntakeStep.status,
      completedSteps: const <IntakeStep>{},
      enforcement: loaded.enforcement.withStatus(params.status),
    );

    await _draftRepository.save(draft, replaceCompletedSteps: true);

    return CaseEditDraft(baseline: loaded, draft: draft);
  }
}

class LoadCaseEditDraftParams extends Equatable {
  const LoadCaseEditDraftParams({required this.caseId, required this.status});

  final String caseId;

  /// Статус, на который меняют статус дела (`PlanStep.switch_status`).
  final EnforcementStatus status;

  @override
  List<Object?> get props => [caseId, status];
}
