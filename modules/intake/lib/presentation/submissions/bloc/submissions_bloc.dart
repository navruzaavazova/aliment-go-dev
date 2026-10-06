import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/load_catalog_use_case.dart';
import 'package:intake/domain/usecases/save_submissions_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

part 'submissions_event.dart';
part 'submissions_state.dart';

/// S4.5 — что уже подавалось: пусто или список подач (SPEC AG-0019).
///
/// Подачи — из черновика сессии анкеты, названия — из каталога. Итог формы
/// подачи (добавить в конец, заменить, удалить) пишется сразу в локальный
/// черновик (`SaveSubmissionsUseCase`); на сервер список уходит снимком
/// по липкой кнопке (D45).
///
/// Липкая кнопка сохраняет шаг и сразу ведёт к ситуации — сеть не ждёт
/// ни у гостя, ни у вошедшего (D51, пересматривает D50): сохранение уже
/// запустило фоновую отправку, а дело, если его ещё нет, создаст S5
/// на первом «Разобрать».
///
/// Указатель анкеты остаётся на S4.5 — повторный вход откроет его.
class SubmissionsBloc extends BaseBloc<SubmissionsEvent, SubmissionsState>
    with UiCommands<IntakeStepCommand> {
  SubmissionsBloc({
    required this._session,
    required this._saver,
    required this._saveSubmissions,
    required this._loadCatalog,
  }) : super(
         SubmissionsState(
           submissions: _session.draft.submissions,
           // Без подач названия не нужны — пустой шаг не ждёт каталог.
           isLoadingCatalog: _session.draft.submissions.isNotEmpty,
         ),
       ) {
    on<SubmissionsEvent>(_onEvent);
  }

  final IntakeSession _session;
  final IntakeStepSaver _saver;
  final SaveSubmissionsUseCase _saveSubmissions;
  final LoadCatalogUseCase _loadCatalog;

  Future<void> _onEvent(
    SubmissionsEvent event,
    Emitter<SubmissionsState> emit,
  ) async {
    switch (event) {
      case SubmissionsStartedEvent():
        await _loadTitles(emit);
        if (!isClosed) emit(state.copyWith(isLoadingCatalog: false));
      case SubmissionsFormFinishedEvent(:final index, :final result):
        await _onFormFinished(emit, index: index, result: result);
      case SubmissionsSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  /// Названия документов подач. Не загрузилось — строки остаются
  /// с `template_id` и пометкой: подачи не теряются.
  Future<void> _loadTitles(Emitter<SubmissionsState> emit) async {
    final ids = {
      for (final submission in state.submissions) submission.templateId,
    };
    final result = await _loadCatalog(ids);
    if (isClosed) return;

    final catalog = result.fold<Catalog?>(
      onSuccess: (catalog) => catalog,
      onFailure: (_) => null,
    );
    if (catalog != null) emit(state.copyWith(catalog: () => catalog));
  }

  Future<void> _onFormFinished(
    Emitter<SubmissionsState> emit, {
    required int? index,
    required SubmissionFormResult result,
  }) async {
    final submissions = [...state.submissions];
    switch ((result, index)) {
      case (SubmissionSaved(:final submission), null):
        submissions.add(submission);
      case (SubmissionSaved(:final submission), final int index):
        submissions[index] = submission;
      case (SubmissionDeleted(), final int index):
        submissions.removeAt(index);
      case (SubmissionDeleted(), null):
        return;
    }

    final draft = _session.draft.copyWith(submissions: submissions);
    final saved = await _saveSubmissions(draft);
    if (isClosed) return;

    saved.fold(
      onSuccess: (_) {
        _session.draft = draft;
        emit(state.copyWith(submissions: submissions));
      },
      onFailure: (AppFailure failure) =>
          addUiCommand(const IntakeDraftNotSavedCommand()),
    );

    // Новый документ мог прийти из свежего каталога, которого здесь нет.
    final catalog = state.catalog;
    final isTitleMissing = state.submissions.any(
      (submission) => catalog?[submission.templateId] == null,
    );
    if (isTitleMissing) await _loadTitles(emit);
  }

  Future<void> _onSubmitted(Emitter<SubmissionsState> emit) async {
    if (state.isSaving) return;

    emit(state.copyWith(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.submissions);
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    addUiCommand(
      isSaved
          ? const IntakeFinishedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
