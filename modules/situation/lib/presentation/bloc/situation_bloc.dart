import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/situation_limits.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/situation_message.dart';
import 'package:situation/domain/usecases/attach_situation_draft_use_case.dart';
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
/// - Вход с S8 (D58, D72): поле — черновик, иначе пустое: прошлого текста
///   нет; на «Это не так» к нему дописывается «Неверно: …». Само
///   предзаполнение черновиком не пишется — только ввод после него.
/// - «Разобрать ситуацию» — [SubmitSituationUseCase]: стена аккаунта, ход
///   принят или уже идёт — к ожиданию S6; сеть — тост, текст на месте.
/// - После анкеты ([SituationArgs.pending]) дела может не быть: шапка
///   «Новое дело», черновик — под служебным ключом. Дело есть на входе или
///   появилось позже (перенос после входа) — шапка с его именем, черновик
///   переходит к делу (D51).
class SituationBloc extends BaseBloc<SituationEvent, SituationState>
    with UiCommands<SituationCommand> {
  SituationBloc({
    required SituationArgs args,
    required this._readDraft,
    required this._saveDraft,
    required this._attachDraft,
    required this._submit,
    required this._pendingCase,
    Duration draftDelay = SituationBloc.draftDelay,
  }) : _isPending = args.isPending,
       _disputedAssumption = args.disputedAssumption,
       _debouncer = Debouncer(delay: draftDelay),
       super(
         SituationState(
           caseId: args.caseId,
           caseTitle: args.caseTitle,
           availableHints: SituationHint.visible(showsHints: args.showsHints),
         ),
       ) {
    on<SituationEvent>(_onEvent);

    if (_isPending) {
      _created = _pendingCase.created.listen(
        (caseRef) => add(SituationCaseCreatedEvent(caseRef)),
      );
    }
  }

  /// Задержка записи черновика: не писать keychain на каждую букву.
  static const Duration draftDelay = Duration(milliseconds: 500);

  final bool _isPending;

  /// Опровергаемое допущение — строка «Неверно: …» в конце поля.
  final String? _disputedAssumption;

  final ReadSituationDraftUseCase _readDraft;
  final SaveSituationDraftUseCase _saveDraft;
  final AttachSituationDraftUseCase _attachDraft;
  final SubmitSituationUseCase _submit;
  final PendingCaseService _pendingCase;
  final Debouncer _debouncer;

  StreamSubscription<CaseRef>? _created;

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
      case SituationSubmittedEvent():
        await _onSubmitted(emit);
      case SituationCaseCreatedEvent(:final caseRef):
        await _onCaseCreated(caseRef, emit);
    }
  }

  Future<void> _onStarted(Emitter<SituationState> emit) async {
    if (_isPending) {
      final caseRef = await _pendingCase.current();
      if (isClosed) return;
      if (caseRef != null) await _onCaseCreated(caseRef, emit);
    }

    final result = await _readDraft(_input.draftKey);
    if (isClosed) return;

    // Не прочитался — репозиторий уже отдал «черновика нет».
    final draft = result.fold(
      onSuccess: (draft) => draft,
      onFailure: onFailure,
    );

    // Пока читали, человек мог начать печатать — его ввод важнее черновика.
    if (state.text.isNotEmpty) {
      emit(state.copyWith(status: SituationStatus.editing));

      return;
    }

    // Черновика нет — поле пустое: прошлого текста нет (D72).
    final hasDraft = draft != null && !draft.isEmpty;
    final base = hasDraft ? draft.text : '';
    final disputed = _disputedAssumption;
    final text = disputed == null
        ? base
        : appendAssumptionCorrection(base, disputed);

    // Без `_onInput`: предзаполнение — не ввод, черновик не пишется (D58).
    emit(
      state.copyWith(
        status: SituationStatus.editing,
        text: text,
        // Чипсы, которых на экране нет (черновик до D73), в ход не уходят.
        hints: hasDraft
            ? draft.hints.where(state.availableHints.contains).toSet()
            : null,
      ),
    );
    if (text.isNotEmpty) addUiCommand(SituationSetTextCommand(text));
  }

  /// Дело из анкеты появилось. Сначала шапка и ключ черновика — запись
  /// ввода с этой минуты идёт под делом, — потом перенос: у дела уже
  /// записанный черновик свежее, и перенос его не перетрёт.
  Future<void> _onCaseCreated(
    CaseRef caseRef,
    Emitter<SituationState> emit,
  ) async {
    if (state.caseId != null) return;

    emit(state.copyWith(caseId: caseRef.id, caseTitle: caseRef.title));
    await _attachDraft(caseRef.id);
  }

  void _onInput(Emitter<SituationState> emit, SituationState next) {
    if (state.isSubmitting) return;

    emit(next);
    _isDraftDirty = true;
    _debouncer.run(_flushDraft);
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
      case SubmitAccepted(:final caseId, :final turnId) ||
          SubmitTurnInProgress(:final caseId, :final turnId):
        addUiCommand(SituationOpenTurnCommand(caseId: caseId, turnId: turnId));
    }
  }

  void _onFailure(AppFailure failure) {
    switch (failure) {
      case NoConnectionFailure():
        addUiCommand(const SituationNoConnectionCommand());
      case CaseArchivedFailure():
        // `409` бывает только у дела: без дела ход не запускался.
        final caseId = state.caseId;
        addUiCommand(
          caseId == null
              ? const SituationSomethingWentWrongCommand()
              : SituationCaseArchivedCommand(caseId),
        );
      // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler` — экран
      // уже уходит на вход, тост поверх лишний. Отмена запроса — не сбой.
      case UnauthorizedFailure() || RequestCancelledFailure():
        break;
      default:
        addUiCommand(const SituationSomethingWentWrongCommand());
    }
  }

  SituationInput get _input => SituationInput(
    caseId: state.caseId,
    text: state.text,
    hints: state.hints,
  );

  /// Записать ввод, если он менялся. Сбой записи экран не останавливает:
  /// use case вернёт ошибку, а репозиторий уже записал её в лог.
  void _flushDraft() {
    if (!_isDraftDirty) return;

    _isDraftDirty = false;
    unawaited(Future<void>.sync(() => _saveDraft(_input)));
  }

  @override
  Future<void> close() {
    unawaited(_created?.cancel());
    _debouncer.cancel();
    // Ушли раньше задержки — ввод не теряется.
    if (!state.isSubmitting) _flushDraft();

    return super.close();
  }
}
