import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/situation_limits.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/usecases/read_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/submit_situation_use_case.dart';
import 'package:situation/presentation/situation_args.dart';

part 'situation_command.dart';
part 'situation_event.dart';
part 'situation_state.dart';

/// S5 · Опишите ситуацию (SPEC модуля 04 §3).
///
/// - Черновик дела — на входе из хранилища, дальше пишется с задержкой
///   [draftDelay] после ввода и чипс; незаписанное дописывается при закрытии
///   экрана и перед отправкой. Системная «назад» черновик сохраняет.
/// - «Разобрать ситуацию» — [SubmitSituationUseCase]: стена аккаунта, ход
///   принят или уже идёт — к ожиданию S6; сеть — тост, текст на месте.
class SituationBloc extends BaseBloc<SituationEvent, SituationState>
    with UiCommands<SituationCommand> {
  SituationBloc({
    required SituationArgs args,
    required this._readDraft,
    required this._saveDraft,
    required this._submit,
    Duration draftDelay = SituationBloc.draftDelay,
  }) : _caseId = args.caseId,
       _debouncer = Debouncer(delay: draftDelay),
       super(SituationState(previousText: args.previousText)) {
    on<SituationEvent>(_onEvent);
  }

  /// Задержка записи черновика: не писать keychain на каждую букву.
  static const Duration draftDelay = Duration(milliseconds: 500);

  final String _caseId;
  final ReadSituationDraftUseCase _readDraft;
  final SaveSituationDraftUseCase _saveDraft;
  final SubmitSituationUseCase _submit;
  final Debouncer _debouncer;

  /// Ввод изменился после последней записи черновика.
  bool _isDraftDirty = false;

  Future<void> _onEvent(
    SituationEvent event,
    Emitter<SituationState> emit,
  ) async {
    switch (event) {
      case SituationStartedEvent():
        await _onStarted(emit);
      case SituationTextChangedEvent(:final text):
        _onInput(emit, state.copyWith(text: text));
      case SituationHintToggledEvent(:final hint):
        final hints = {...state.hints};
        if (!hints.remove(hint)) hints.add(hint);
        _onInput(emit, state.copyWith(hints: hints));
      case SituationPreviousInsertedEvent():
        _onPreviousInserted(emit);
      case SituationSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  Future<void> _onStarted(Emitter<SituationState> emit) async {
    final result = await _readDraft(_caseId);
    if (isClosed) return;

    // Не прочитался — репозиторий уже отдал «черновика нет».
    final draft = result.fold(
      onSuccess: (draft) => draft,
      onFailure: onFailure,
    );

    // Пока читали, человек мог начать печатать — его ввод важнее черновика.
    if (draft == null || draft.isEmpty || state.text.isNotEmpty) {
      emit(state.copyWith(status: SituationStatus.editing));

      return;
    }

    emit(
      state.copyWith(
        status: SituationStatus.editing,
        text: draft.text,
        hints: draft.hints,
      ),
    );
    addUiCommand(SituationSetTextCommand(draft.text));
  }

  void _onInput(Emitter<SituationState> emit, SituationState next) {
    if (state.isSubmitting) return;

    emit(next);
    _isDraftDirty = true;
    _debouncer.run(_flushDraft);
  }

  void _onPreviousInserted(Emitter<SituationState> emit) {
    final previous = state.previousText;
    if (previous == null || !state.showsPrevious) return;

    _onInput(emit, state.copyWith(text: previous));
    addUiCommand(SituationSetTextCommand(previous));
  }

  Future<void> _onSubmitted(Emitter<SituationState> emit) async {
    if (!state.canSubmit) return;

    // Ввод уйдёт в черновик вместе с отправкой.
    _debouncer.cancel();
    _isDraftDirty = false;

    emit(state.copyWith(status: SituationStatus.submitting));
    final result = await _submit(_input);
    if (isClosed) return;

    result.fold(
      onSuccess: (outcome) => _onOutcome(outcome, emit),
      onFailure: (failure) {
        emit(state.copyWith(status: SituationStatus.editing));
        _onFailure(failure);
      },
    );
  }

  void _onOutcome(SubmitOutcome outcome, Emitter<SituationState> emit) {
    switch (outcome) {
      case SubmitNeedsAccount():
        emit(state.copyWith(status: SituationStatus.editing));
        addUiCommand(const SituationShowAccountWallCommand());
      // Статус остаётся `submitting`: экран уходит, второго запроса не нужно.
      case SubmitAccepted(:final turnId) || SubmitTurnInProgress(:final turnId):
        addUiCommand(SituationOpenTurnCommand(caseId: _caseId, turnId: turnId));
    }
  }

  void _onFailure(AppFailure failure) {
    switch (failure) {
      case NoConnectionFailure():
        addUiCommand(const SituationNoConnectionCommand());
      // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler` — экран
      // уже уходит на вход, тост поверх лишний. Отмена запроса — не сбой.
      case UnauthorizedFailure() || RequestCancelledFailure():
        break;
      default:
        addUiCommand(const SituationSomethingWentWrongCommand());
    }
  }

  SituationInput get _input =>
      SituationInput(caseId: _caseId, text: state.text, hints: state.hints);

  /// Записать ввод, если он менялся. Сбой записи экран не останавливает:
  /// use case вернёт ошибку, а репозиторий уже записал её в лог.
  void _flushDraft() {
    if (!_isDraftDirty) return;

    _isDraftDirty = false;
    unawaited(Future<void>.sync(() => _saveDraft(_input)));
  }

  @override
  Future<void> close() {
    _debouncer.cancel();
    // Ушли раньше задержки — ввод не теряется.
    if (!state.isSubmitting) _flushDraft();

    return super.close();
  }
}
