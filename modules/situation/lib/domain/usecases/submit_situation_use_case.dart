import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/failures/case_not_created_failure.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';
import 'package:situation/domain/situation_message.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:tokens/tokens.dart';

/// «Разобрать ситуацию» (S5): стена аккаунта, создание дела из анкеты
/// или запуск хода.
///
/// - Сессии нет — [SubmitNeedsAccount] без запроса: ввод записан в черновик,
///   после входа он на месте (SPEC модуля 04 §4).
/// - Дела ещё нет (S5 после анкеты, D51) — [PendingCaseService.ensureCreated],
///   черновик переходит к делу. Нет сети — `NoConnectionFailure`, прочее —
///   [CaseNotCreatedFailure]: ход не запускается, текст на месте.
/// - Ключ идемпотентности: тот же `message`, что уходил, — тот же ключ
///   (ответ `202` мог потеряться), другой — новый. Ключ и `message`
///   записываются в черновик **до** запроса.
/// - `202` — [SubmitAccepted], черновик дела стёрт: текст теперь в деле.
/// - `409 turn_in_progress` — [SubmitTurnInProgress]: ввод остаётся, ключ
///   и `message` забываются — ничего не создано, и повтор после конца того
///   хода должен уйти новым ходом.
/// - Сеть и прочее — `Result.failure`, черновик на месте.
class SubmitSituationUseCase extends UseCase<SubmitOutcome, SituationInput> {
  const SubmitSituationUseCase({
    required this._tokensService,
    required this._turnRepository,
    required this._pendingCase,
    required this._draftRepository,
    required this._uuid,
    required this._logger,
  });

  final TokensService _tokensService;
  final TurnRepository _turnRepository;
  final PendingCaseService _pendingCase;
  final SituationDraftRepository _draftRepository;
  final UuidGenerator _uuid;
  final Logger _logger;

  @override
  Future<SubmitOutcome> makeRequest(SituationInput params) async {
    if (!await _tokensService.hasLiveSession()) {
      await _draftRepository.saveInput(
        params.draftKey,
        text: params.text,
        hints: params.hints,
      );

      return const SubmitNeedsAccount();
    }

    final caseId = params.caseId ?? await _createCase();

    final message = composeSituationMessage(params.text, params.hints);
    final stored = await _draftRepository.read(caseId);
    final storedKey = stored?.idempotencyKey;
    final idempotencyKey = storedKey != null && stored?.sentMessage == message
        ? storedKey
        : _uuid.v4();

    await _draftRepository.markSending(
      caseId,
      SituationDraft(
        text: params.text,
        hints: params.hints,
        idempotencyKey: idempotencyKey,
        sentMessage: message,
      ),
    );

    try {
      final turnId = await _turnRepository.createTurn(
        caseId: caseId,
        input: MessageTurnInput(message),
        idempotencyKey: idempotencyKey,
      );
      await _draftRepository.remove(caseId);

      return SubmitAccepted(caseId: caseId, turnId: turnId);
    } on TurnInProgressFailure catch (failure) {
      await _draftRepository.forgetSending(caseId);

      return SubmitTurnInProgress(caseId: caseId, turnId: failure.turnId);
    }
  }

  /// Дело из анкеты — есть или создаётся; черновик без дела переходит к нему.
  Future<String> _createCase() async {
    switch (await _pendingCase.ensureCreated()) {
      case PendingCaseCreated(:final caseRef):
        await _draftRepository.rebind(
          from: SituationDraftRepository.pendingKey,
          to: caseRef.id,
        );

        return caseRef.id;
      case PendingCaseFailed(reason: PendingCaseFailure.noConnection):
        throw const NoConnectionFailure();
      case PendingCaseFailed(:final reason):
        throw CaseNotCreatedFailure(message: 'Дело не создано: $reason');
      case PendingCaseAbsent():
        // На S5 после анкеты черновик анкеты есть всегда — нет его, значит
        // стёрт по пути (удаление дела, конец сессии): баг пути, не сети.
        _logger.warning('S5 без дела, а черновика анкеты нет');

        throw const CaseNotCreatedFailure(message: 'Черновика анкеты нет');
    }
  }
}
