import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:submissions/domain/entities/exit_step.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submission_edit_request.dart';
import 'package:submissions/domain/entities/submission_item.dart';
import 'package:submissions/domain/entities/submissions_form_outcome.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/domain/usecases/load_my_submissions_use_case.dart';

part 'my_submissions_command.dart';
part 'my_submissions_event.dart';
part 'my_submissions_state.dart';

/// «Мои подачи» (SPEC AG-0023 §2): подачи дела по вкладкам со сроком
/// и выходом.
///
/// - Загрузка — [LoadMySubmissionsUseCase]: скелеты, затем список или «Нет
///   подач». Нет сети, `5xx` — ошибка с «Повторить», `404` — «Дело не
///   найдено» к списку дел.
/// - Вкладка по умолчанию — «Активные», при нуле — «С ответом»; выбранная
///   держится при обновлении списка.
/// - Карточка, «Ответ пришёл», «Добавить дату вручения» — форма S4.5b
///   правки; «Отметить подачу» — S4.5a → S4.5b. Итог формы приходит с
///   делом — список собирается из него без `getCase`. Удалили — тост;
///   подачи уже нет — тост и перечитать; дела нет — `404`.
/// - Выход — S9 документа-выхода: «в плане» — со шагом, иначе «из
///   каталога». Вернулись с изменениями — перечитать дело.
/// - Что-то поменялось ([MySubmissionsState.changed]) — «Назад» отдаёт это
///   открывшему: S8 перечитает план.
class MySubmissionsBloc extends BaseBloc<MySubmissionsEvent, MySubmissionsState>
    with UiCommands<MySubmissionsCommand> {
  MySubmissionsBloc({required SubmissionsTarget target, required this._load})
    : super(MySubmissionsState(target: target)) {
    on<MySubmissionsRequested>(_onRequested, transformer: droppable());
    on<MySubmissionsFormFinished>(_onFormFinished, transformer: sequential());
    on<MySubmissionsExitClosed>(_onExitClosed, transformer: sequential());
    on<MySubmissionsEvent>(_onEvent);
  }

  final LoadMySubmissionsUseCase _load;

  void _onEvent(MySubmissionsEvent event, Emitter<MySubmissionsState> emit) {
    switch (event) {
      case MySubmissionsTabSelected(:final tab):
        emit(state.copyWith(tab: tab));
      case MySubmissionsCardTapped(:final submissionId):
        _edit(submissionId, SubmissionEditFocus.none);
      case MySubmissionsResponseArrivedTapped(:final submissionId):
        _edit(submissionId, SubmissionEditFocus.response);
      case MySubmissionsAddDeliveryTapped(:final submissionId):
        _edit(submissionId, SubmissionEditFocus.deliveredAt);
      case MySubmissionsExitTapped(:final submissionId):
        final item = state.data?.itemOf(submissionId);
        final templateId = item?.track?.exitTemplateId;
        if (item == null || templateId == null) return;
        addUiCommand(
          MySubmissionsOpenExitCommand(templateId, step: item.exitStep),
        );
      case MySubmissionsMarkTapped():
        addUiCommand(MySubmissionsOpenMarkCommand(state.target.caseId));
      case MySubmissionsBackTapped():
        addUiCommand(MySubmissionsCloseCommand(changed: state.changed));
      case MySubmissionsToCasesTapped():
        addUiCommand(const MySubmissionsToCasesCommand());
      case MySubmissionsRequested() ||
          MySubmissionsFormFinished() ||
          MySubmissionsExitClosed():
        // Разбирают свои обработчики.
        break;
    }
  }

  /// Правка — только у подачи с `id` (D63).
  void _edit(String submissionId, SubmissionEditFocus focus) {
    final item = state.data?.itemOf(submissionId);
    if (item == null || !item.canEdit) return;

    addUiCommand(
      MySubmissionsOpenEditCommand(
        SubmissionEditRequest(
          caseId: state.target.caseId,
          submission: item.submission,
          document: item.document,
          track: item.track,
          focus: focus,
        ),
      ),
    );
  }

  Future<void> _onRequested(
    MySubmissionsRequested event,
    Emitter<MySubmissionsState> emit,
  ) async {
    emit(state.copyWith(phase: MySubmissionsPhase.loading));
    await _reload(emit, showErrors: true);
  }

  Future<void> _onFormFinished(
    MySubmissionsFormFinished event,
    Emitter<MySubmissionsState> emit,
  ) async {
    switch (event.outcome) {
      case null:
        return;
      case SubmissionsCaseChanged(:final caseEntity):
        emit(state.copyWith(changed: true));
        await _reload(emit, caseEntity: caseEntity);
      case SubmissionsSubmissionRemoved(:final caseEntity):
        emit(state.copyWith(changed: true));
        addUiCommand(const MySubmissionsDeletedToast());
        await _reload(emit, caseEntity: caseEntity);
      case SubmissionsSubmissionGone():
        addUiCommand(const MySubmissionsGoneToast());
        _load.forgetCase();
        await _reload(emit);
      case SubmissionsCaseGone():
        emit(
          state.copyWith(
            phase: MySubmissionsPhase.error,
            error: MySubmissionsError.notFound,
          ),
        );
      // Завершили на другом устройстве (Д-112): тост показала форма,
      // дело перечитывается — экран откроется только для чтения.
      // `changed` — экран под «Мои подачи» (S8, S9) тоже перечитается.
      case SubmissionsCaseArchived():
        emit(state.copyWith(changed: true));
        _load.forgetCase();
        await _reload(emit);
    }
  }

  Future<void> _onExitClosed(
    MySubmissionsExitClosed event,
    Emitter<MySubmissionsState> emit,
  ) async {
    if (!event.changed) return;

    emit(state.copyWith(changed: true));
    _load.forgetCase();
    await _reload(emit);
  }

  /// Собрать экран. [showErrors] — первая загрузка и «Повторить»: ошибка
  /// уводит в состояние ошибки. Тихое обновление после формы и S9 ошибку
  /// сети не показывает — остаётся показанный список; `404` дела —
  /// показывает всегда.
  Future<void> _reload(
    Emitter<MySubmissionsState> emit, {
    Case? caseEntity,
    bool showErrors = false,
  }) async {
    final result = await _load(
      LoadMySubmissionsParams(state.target, caseEntity: caseEntity),
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (data) {
        final wasShown = state.phase == MySubmissionsPhase.list;
        emit(
          state.copyWith(
            phase: data.isEmpty
                ? MySubmissionsPhase.empty
                : MySubmissionsPhase.list,
            data: data,
            tab: wasShown ? null : data.summary.defaultTab,
          ),
        );
      },
      onFailure: (failure) {
        final error = switch (failure) {
          CaseNotFoundFailure() => MySubmissionsError.notFound,
          NoConnectionFailure() => MySubmissionsError.offline,
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          UnauthorizedFailure() || RequestCancelledFailure() => null,
          _ => MySubmissionsError.server,
        };
        final shows =
            error == MySubmissionsError.notFound ||
            (showErrors && error != null);
        if (!shows) return;

        emit(state.copyWith(phase: MySubmissionsPhase.error, error: error));
      },
    );
  }
}
