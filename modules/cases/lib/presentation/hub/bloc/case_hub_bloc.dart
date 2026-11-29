import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_actions_resolver.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_actions_menu.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/entities/removal_details.dart';
import 'package:cases/domain/fact_sections.dart';
import 'package:cases/domain/failures/case_hub_offline_failure.dart';
import 'package:cases/domain/usecases/load_case_hub_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'case_hub_command.dart';
part 'case_hub_event.dart';
part 'case_hub_state.dart';

/// Хаб дела S3 (D68, «02 Дела»): сводка, текущий план, счётчики
/// документов, факты только для чтения.
///
/// - Загрузка — [LoadCaseHubUseCase]: дело, план, каталог. Нет сети, `5xx`
///   — ошибка с «Повторить» (добирает недостающее); `404` дела — «Дело не
///   найдено» к списку дел.
/// - Возврат на S3 — тихо перечитать всё: план и факты могли смениться.
///   Сеть пропала — остаётся показанное; `404` — показывается всегда.
/// - Идёт разбор (`active_turn_id`) — главное действие «Смотреть разбор»
///   ведёт на S6 этого хода, нового не запускает.
/// - Главное действие: план есть — «Ситуация изменилась», черновик —
///   «Описать ситуацию», устарел — «Обновить план»: всё на S5 с прошлым
///   текстом. `stop` — «Что делать дальше», S8 stop.
/// - «Открыть план» и «Все документы» — S8 по ходу плана (S3.D нет).
///   «Заполнить» — анкета, только у дела из её черновика.
/// - Действия с делом (AG-0031) — шит из `more_horiz`, как на S2. Удаление
///   уходит в общую очередь и уводит на S2: тост «Отменить» там. Завершение —
///   тост и на S2. Завершённое дело — только чтение, «Вернуть в работу».
/// - «Факты дела» сворачиваются (AG-0051, D85): пока пользователь не
///   трогал заголовок, при плане свёрнуты, без плана — раскрыты; план
///   появился при тихом перечитывании — свернутся сами. Выбор и раскрытые
///   секции живут, пока S3 в стеке: новый вход с S2 — новый блок.
class CaseHubBloc extends BaseBloc<CaseHubEvent, CaseHubState>
    with UiCommands<CaseHubCommand> {
  CaseHubBloc({
    required String caseId,
    required this._load,
    required this._setArchived,
    required this._removals,
  }) : super(CaseHubState(caseId: caseId)) {
    on<CaseHubLoadEvent>(_onLoad, transformer: sequential());
    on<CaseHubArchiveConfirmed>(
      (_, emit) => _setArchivedTo(emit, isArchived: true),
      transformer: droppable(),
    );
    on<CaseHubRestoreTapped>(
      (_, emit) => _setArchivedTo(emit, isArchived: false),
      transformer: droppable(),
    );
    on<CaseHubEvent>(_onEvent);
  }

  final LoadCaseHubUseCase _load;
  final SetCaseArchivedUseCase _setArchived;
  final CaseRemovalQueue _removals;

  void _onEvent(CaseHubEvent event, Emitter<CaseHubState> emit) {
    final data = state.data;

    switch (event) {
      case CaseHubFactsToggled():
        _toggleFacts(data, emit);
      case CaseHubFactToggled(:final kind):
        final expanded = {...state.expanded};
        if (!expanded.remove(kind)) expanded.add(kind);
        emit(state.copyWith(expanded: expanded));
      case CaseHubFillTapped():
        if (data?.canFillIntake ?? false) {
          addUiCommand(const CaseHubOpenIntakeCommand());
        }
      case CaseHubPlanTapped():
        final turnId = data?.plan?.turnId;
        if (turnId != null) addUiCommand(CaseHubOpenPlanCommand(turnId));
      case CaseHubMainActionTapped():
        if (data == null) return;
        final activeTurnId = data.activeTurnId;
        final stopTurnId = data.stopTurnId;
        addUiCommand(
          activeTurnId != null
              ? CaseHubOpenTurnCommand(activeTurnId)
              : data.kind == CaseHubKind.stop && stopTurnId != null
              ? CaseHubOpenPlanCommand(stopTurnId)
              : CaseHubOpenSituationCommand(
                  caseTitle: data.title,
                  enforcementStatus: data.facts.enforcement?.status,
                ),
        );
      case CaseHubBackTapped():
        addUiCommand(const CaseHubBackCommand());
      case CaseHubToCasesTapped():
        addUiCommand(const CaseHubToCasesCommand());
      case CaseHubActionsTapped():
        final summary = data?.summary;
        if (summary != null) {
          addUiCommand(
            CaseHubShowActionsCommand(CaseActionsResolver.forCase(summary)),
          );
        }
      case CaseHubActionChosen(:final action):
        _onActionChosen(action, data);
      case CaseHubDeleteConfirmed():
        _removals.schedule(CaseDeletion(state.caseId));
        addUiCommand(const CaseHubBackCommand());
      case CaseHubSubmissionsTapped():
        if (data == null) return;
        addUiCommand(
          CaseHubOpenSubmissionsCommand(
            caseTitle: data.title,
            turnId: data.plan?.turnId,
          ),
        );
      case CaseHubHistoryTapped():
        if (data == null) return;
        addUiCommand(CaseHubOpenHistoryCommand(data.title));
      case CaseHubLoadEvent() ||
          CaseHubArchiveConfirmed() ||
          CaseHubRestoreTapped():
        // Разбирают свои обработчики.
        break;
    }
  }

  /// «Факты дела» целиком (AG-0051): выбор записывается поверх правила по
  /// умолчанию; дела ещё нет — нечего сворачивать.
  void _toggleFacts(CaseHubData? data, Emitter<CaseHubState> emit) {
    if (data == null) return;

    emit(state.copyWith(factsExpanded: !state.isFactsExpanded(data)));
  }

  void _onActionChosen(CaseAction action, CaseHubData? data) {
    final summary = data?.summary;
    if (summary == null) return;

    switch (action) {
      case CaseAction.rename:
        addUiCommand(CaseHubOpenRenameCommand(summary));
      case CaseAction.archive:
        addUiCommand(const CaseHubConfirmArchiveCommand());
      case CaseAction.restore:
        add(const CaseHubRestoreTapped());
      case CaseAction.delete:
        addUiCommand(
          CaseHubConfirmDeleteCommand(
            summary,
            RemovalDetails.of(summary, draftStep: data?.state.draftStep),
          ),
        );
      // Анкеты без дела на S3 нет.
      case CaseAction.deleteDraft:
        break;
    }
  }

  /// Завершить — тост и на S2, дело уходит в «Завершённые». Вернуть —
  /// кнопка в загрузке, тост, S3 перечитывается. Ошибка — тост «Повторить»
  /// (Д-109); идёт ход или статус уже другой (`409`) — перечитать.
  Future<void> _setArchivedTo(
    Emitter<CaseHubState> emit, {
    required bool isArchived,
  }) async {
    if (!isArchived) emit(state.copyWith(isRestoring: true));
    final result = await _setArchived(
      SetCaseArchivedParams(caseId: state.caseId, isArchived: isArchived),
    );
    if (isClosed) return;
    emit(state.copyWith(isRestoring: false));

    final failedToast = isArchived
        ? CaseHubActionToast.archiveFailed
        : CaseHubActionToast.restoreFailed;
    final reread = result.fold(
      onSuccess: (_) {
        addUiCommand(
          CaseHubActionToastCommand(
            isArchived
                ? CaseHubActionToast.archived
                : CaseHubActionToast.restored,
          ),
        );
        if (isArchived) addUiCommand(const CaseHubBackCommand());

        return !isArchived;
      },
      onFailure: (failure) {
        switch (failure) {
          case CaseArchivedFailure():
            break;
          case TurnInProgressFailure():
            addUiCommand(CaseHubActionToastCommand(failedToast));
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          case UnauthorizedFailure() || RequestCancelledFailure():
            return false;
          default:
            addUiCommand(
              CaseHubActionToastCommand(
                failedToast,
                retry: isArchived
                    ? const CaseHubArchiveConfirmed()
                    : const CaseHubRestoreTapped(),
              ),
            );

            return false;
        }

        return true;
      },
    );
    if (!reread) return;

    _load.forget();
    await _reload(emit, showErrors: false);
  }

  Future<void> _onLoad(
    CaseHubLoadEvent event,
    Emitter<CaseHubState> emit,
  ) async {
    switch (event) {
      case CaseHubRequested():
        emit(state.copyWith(phase: CaseHubPhase.loading));
        await _reload(emit, showErrors: true);
      case CaseHubRefreshed():
        _load.forget();
        await _reload(emit, showErrors: state.phase != CaseHubPhase.ready);
    }
  }

  Future<void> _reload(
    Emitter<CaseHubState> emit, {
    required bool showErrors,
  }) async {
    final result = await _load(state.caseId);
    if (isClosed) return;

    result.fold(
      onSuccess: (data) => emit(
        state.copyWith(
          phase: CaseHubPhase.ready,
          data: data,
          error: const ValueWrapper(null),
          cachedHeader: const ValueWrapper(null),
        ),
      ),
      onFailure: (failure) {
        final error = switch (failure) {
          CaseNotFoundFailure() => CaseHubError.notFound,
          CaseHubOfflineFailure() ||
          NoConnectionFailure() => CaseHubError.offline,
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          UnauthorizedFailure() || RequestCancelledFailure() => null,
          _ => CaseHubError.server,
        };
        final shows =
            error == CaseHubError.notFound || (showErrors && error != null);
        if (!shows) return;

        emit(
          state.copyWith(
            phase: CaseHubPhase.error,
            error: ValueWrapper(error),
            cachedHeader: failure is CaseHubOfflineFailure
                ? ValueWrapper(failure.cached)
                : null,
          ),
        );
      },
    );
  }
}
