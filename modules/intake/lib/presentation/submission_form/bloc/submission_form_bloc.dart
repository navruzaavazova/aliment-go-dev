import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

part 'submission_form_command.dart';
part 'submission_form_event.dart';
part 'submission_form_state.dart';

/// Форма подачи S4.5b.
///
/// Проверка — по «Сохранить подачу», как в анкете (SPEC AG-0019 §5): ошибки
/// у полей, прокрутка к первой, правка поля снимает его ошибку; кнопка
/// активна всегда. Дальше — по источнику ([SubmissionFormArgs]):
/// - из анкеты форма ничего не пишет: итог [SubmissionFormResult] командой,
///   его записывает S4.5;
/// - из плана подача уходит в дело ([AddSubmissionUseCase], D62). Пока
///   пишется, кнопка в загрузке, поля и «назад» не действуют. `422` —
///   ошибки у полей или тост, `404` — [SubmissionCaseGone], сеть и `5xx` —
///   тост с «Повторить», введённое на месте. Под датой — срок ответа
///   по сроку шага ([DeadlineResolver.dueAfterDelivery]).
class SubmissionFormBloc
    extends BaseBloc<SubmissionFormEvent, SubmissionFormState>
    with UiCommands<SubmissionFormCommand> {
  SubmissionFormBloc({
    required SubmissionFormArgs args,
    required this._clock,
    required this._resolver,
    required this._addSubmission,
  }) : super(_initialState(args, today: _clock.today(), resolver: _resolver)) {
    on<SubmissionFormSaveTappedEvent>(_onSave, transformer: droppable());
    on<SubmissionFormEvent>(_onEvent);
  }

  static SubmissionFormState _initialState(
    SubmissionFormArgs args, {
    required DateTime today,
    required DeadlineResolver resolver,
  }) {
    final form = SubmissionForm.fromArgs(args, today: today);
    final plan = args.plan;

    return SubmissionFormState(
      form: form,
      isEditing: args.isEditing,
      plan: plan,
      dueDate: _dueDateOf(form, plan, resolver),
    );
  }

  final Clock _clock;
  final DeadlineResolver _resolver;
  final AddSubmissionUseCase _addSubmission;

  void _onEvent(SubmissionFormEvent event, Emitter<SubmissionFormState> emit) {
    // Пока подача пишется, форма не меняется и не закрывается.
    if (state.isSaving) return;

    final form = state.form;

    switch (event) {
      case SubmissionFormChannelChangedEvent(:final channel):
        final next = form.withChannel(channel);
        // Лично даты вручения нет — и ошибки у неё тоже.
        emit(
          state.copyWith(
            form: next,
            errors: next.isPost
                ? state.errors
                : state.without(SubmissionField.deliveredAt),
            dueDate: () => _dueDate(next),
          ),
        );
      case SubmissionFormDateChangedEvent(:final field, :final text):
        final next = form.withDate(field, text);
        emit(
          state.copyWith(
            form: next,
            errors: state.without(field),
            dueDate: () => _dueDate(next),
          ),
        );
      case SubmissionFormAnswerSelectedEvent(:final answer):
        final next = form.withAnswer(answer);
        final errors = state.without(SubmissionField.response);
        if (!next.showsResponseAt) errors.remove(SubmissionField.responseAt);
        emit(state.copyWith(form: next, errors: errors));
      case SubmissionFormDocumentChangedEvent(:final item):
        emit(
          state.copyWith(
            form: form.withDocument(item),
            errors: state.without(SubmissionField.response),
          ),
        );
      case SubmissionFormSaveTappedEvent():
        // Разбирает свой обработчик.
        break;
      case SubmissionFormBackTappedEvent():
        addUiCommand(const SubmissionFormCloseCommand());
      case SubmissionFormDeleteTappedEvent():
        addUiCommand(const SubmissionFormConfirmDeleteCommand());
      case SubmissionFormDeleteConfirmedEvent():
        addUiCommand(const SubmissionFormFinishCommand(SubmissionDeleted()));
    }
  }

  Future<void> _onSave(
    SubmissionFormSaveTappedEvent event,
    Emitter<SubmissionFormState> emit,
  ) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(SubmissionFormScrollToFieldCommand(errors.keys.first));

      return;
    }

    final submission = state.form.toSubmission();
    final plan = state.plan;
    if (plan == null) {
      addUiCommand(SubmissionFormFinishCommand(SubmissionSaved(submission)));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final result = await _addSubmission(
      AddSubmissionParams(caseId: plan.caseId, submission: submission),
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (caseEntity) {
        emit(state.copyWith(isSaving: false));
        addUiCommand(
          SubmissionFormFinishCommand(
            SubmissionAdded(caseEntity, submission: submission),
          ),
        );
      },
      onFailure: (failure) => _onSaveFailure(failure, emit),
    );
  }

  void _onSaveFailure(AppFailure failure, Emitter<SubmissionFormState> emit) {
    emit(state.copyWith(isSaving: false));

    switch (failure) {
      case FieldValidationFailure(:final fields, :final fieldMessages):
        final rejected = _rejectedFields({...fields, ...fieldMessages.keys});
        if (rejected.isEmpty) {
          addUiCommand(const SubmissionFormSaveFailedToast(canRetry: false));

          return;
        }

        emit(
          state.copyWith(
            errors: {
              ...state.errors,
              for (final field in rejected.keys) field: IntakeError.rejected,
            },
            rejectedTexts: {
              for (final MapEntry(key: field, value: path) in rejected.entries)
                field: ?fieldMessages[path],
            },
          ),
        );
        // Прокрутка — к первому полю в порядке экрана.
        final first = [
          for (final field in SubmissionField.values)
            if (rejected.containsKey(field)) field,
        ].first;
        addUiCommand(SubmissionFormScrollToFieldCommand(first));
      case CaseNotFoundFailure():
        addUiCommand(const SubmissionFormFinishCommand(SubmissionCaseGone()));
      // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
      case UnauthorizedFailure(statusCode: 401) || RequestCancelledFailure():
        break;
      default:
        addUiCommand(const SubmissionFormSaveFailedToast(canRetry: true));
    }
  }

  /// Пути `422` → поля формы. Лично `delivered_at` = `submitted_at`:
  /// ошибка вручения встаёт у даты подачи. Прочие пути (`template_id`)
  /// формой не исправить.
  Map<SubmissionField, String> _rejectedFields(Set<String> paths) {
    final isPost = state.form.isPost;
    final fields = <SubmissionField, String>{};
    for (final path in paths) {
      final field = switch (path) {
        'submitted_at' => SubmissionField.submittedAt,
        'delivered_at' when isPost => SubmissionField.deliveredAt,
        'delivered_at' => SubmissionField.submittedAt,
        _ => null,
      };
      if (field != null) fields.putIfAbsent(field, () => path);
    }

    return fields;
  }

  DateTime? _dueDate(SubmissionForm form) =>
      _dueDateOf(form, state.plan, _resolver);

  /// Срок ответа по сроку шага от даты вручения; без плана — `null`.
  static DateTime? _dueDateOf(
    SubmissionForm form,
    SubmissionPlanContext? plan,
    DeadlineResolver resolver,
  ) {
    final deadline = plan?.deadline;
    final deliveredOn = form.deliveredOn;
    if (deadline == null || deliveredOn == null) return null;

    return resolver.dueAfterDelivery(deadline, deliveredOn);
  }
}
