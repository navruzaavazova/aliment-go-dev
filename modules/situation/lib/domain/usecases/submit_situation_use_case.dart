import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';
import 'package:situation/domain/situation_message.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:tokens/tokens.dart';

/// «Разобрать ситуацию» (S5): стена аккаунта или запуск хода.
///
/// - Сессии нет — [SubmitNeedsAccount] без запроса: ввод записан в черновик,
///   после входа он на месте (SPEC модуля 04 §4).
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
    required this._draftRepository,
    required this._uuid,
  });

  final TokensService _tokensService;
  final TurnRepository _turnRepository;
  final SituationDraftRepository _draftRepository;
  final UuidGenerator _uuid;

  @override
  Future<SubmitOutcome> makeRequest(SituationInput params) async {
    final caseId = params.caseId;

    if (!await _tokensService.hasLiveSession()) {
      await _draftRepository.saveInput(
        caseId,
        text: params.text,
        hints: params.hints,
      );

      return const SubmitNeedsAccount();
    }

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
        message: message,
        idempotencyKey: idempotencyKey,
      );
      await _draftRepository.remove(caseId);

      return SubmitAccepted(turnId);
    } on TurnInProgressFailure catch (failure) {
      await _draftRepository.forgetSending(caseId);

      return SubmitTurnInProgress(failure.turnId);
    }
  }
}
