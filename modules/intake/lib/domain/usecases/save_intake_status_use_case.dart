import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Конец шага статуса производства (D73): статус и ответ о листе (D84) —
/// в черновик, шаг — пройденным, указатель — на следующий шаг маршрута,
/// отправка — фоном, как у `SaveIntakeStepUseCase`.
///
/// Статус сменился — черновик собирается `IntakeDraft.withStatusChanged`,
/// ответ о листе сменился — `IntakeDraft.withWritSentChanged`; черновик
/// пишется с заменой набора пройденных шагов: шаги вне нового маршрута
/// из него уходят. Только здесь набор сужается; обычное сохранение шага
/// его объединяет. Ничего не сменилось — черновик не трогается, только шаг
/// становится пройденным. В анкете готового дела смена ответа о листе
/// не стирает стороны и ИД и возвращает «Подачу листа» к значениям дела
/// ([SaveIntakeStatusParams.caseBaseline], D84).
///
/// Возвращает записанный черновик — сессия анкеты держит его последним
/// сохранённым. Не записался — `IntakeDraftNotSavedFailure`.
class SaveIntakeStatusUseCase
    extends UseCase<IntakeDraft, SaveIntakeStatusParams> {
  const SaveIntakeStatusUseCase({
    required this._draftRepository,
    required this._syncService,
  });

  final IntakeDraftRepository _draftRepository;
  final IntakeSyncService _syncService;

  @override
  Future<IntakeDraft> makeRequest(SaveIntakeStatusParams params) async {
    final current = params.draft;
    final isStatusChanged = current.enforcement.status != params.status;
    final withStatus = isStatusChanged
        ? current.withStatusChanged(params.status)
        : current;
    // Ответ о листе — только при «не возбуждено» (D84).
    final writSent = params.status == EnforcementStatus.notOpened
        ? params.writSent
        : null;
    final isWritChanged = withStatus.enforcement.writSent != writSent;
    final changed = isWritChanged
        ? withStatus.withWritSentChanged(
            writSent: writSent,
            caseBaseline: params.caseBaseline,
          )
        : withStatus;
    final isChanged = isStatusChanged || isWritChanged;
    final draft = changed.copyWith(
      step: changed.route.next(IntakeStep.status) ?? IntakeStep.status,
      completedSteps: {...changed.completedSteps, IntakeStep.status},
    );

    await _draftRepository.save(draft, replaceCompletedSteps: isChanged);

    // Намеренно без await: анкета не ждёт сеть (D45).
    unawaited(_syncService.sync());

    return draft;
  }
}

class SaveIntakeStatusParams extends Equatable {
  const SaveIntakeStatusParams({
    required this.draft,
    required this.status,
    this.writSent,
    this.caseBaseline,
  });

  /// Последний сохранённый черновик анкеты.
  final IntakeDraft draft;

  final EnforcementStatus status;

  /// «Вы уже направляли исполнительный лист в ОСП?» — при «не возбуждено»;
  /// при другом статусе не читается.
  final bool? writSent;

  /// Анкета готового дела — дело, каким оно пришло (D84); у нового дела
  /// `null`.
  final IntakeDraft? caseBaseline;

  @override
  List<Object?> get props => [draft, status, writSent, caseBaseline];
}
