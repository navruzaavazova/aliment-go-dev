import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

part 'submission_form_command.dart';
part 'submission_form_event.dart';
part 'submission_form_state.dart';

/// Форма подачи S4.5b. Ничего не пишет: итог — [SubmissionFormResult]
/// командой, его записывает тот, кто форму открыл (S4.5).
///
/// Проверка — по «Сохранить подачу», как в анкете (SPEC §5): ошибки
/// у полей, прокрутка к первой, правка поля снимает его ошибку; кнопка
/// активна всегда.
class SubmissionFormBloc
    extends BaseBloc<SubmissionFormEvent, SubmissionFormState>
    with UiCommands<SubmissionFormCommand> {
  SubmissionFormBloc({required SubmissionFormArgs args, required this._clock})
    : super(
        SubmissionFormState(
          form: SubmissionForm.fromArgs(args),
          isEditing: args.isEditing,
        ),
      ) {
    on<SubmissionFormEvent>(_onEvent);
  }

  final Clock _clock;

  void _onEvent(SubmissionFormEvent event, Emitter<SubmissionFormState> emit) {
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
          ),
        );
      case SubmissionFormDateChangedEvent(:final field, :final text):
        emit(
          state.copyWith(
            form: form.withDate(field, text),
            errors: state.without(field),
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
        _onSave(emit);
      case SubmissionFormDeleteTappedEvent():
        addUiCommand(const SubmissionFormConfirmDeleteCommand());
      case SubmissionFormDeleteConfirmedEvent():
        addUiCommand(const SubmissionFormFinishCommand(SubmissionDeleted()));
    }
  }

  void _onSave(Emitter<SubmissionFormState> emit) {
    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(SubmissionFormScrollToFieldCommand(errors.keys.first));

      return;
    }

    addUiCommand(
      SubmissionFormFinishCommand(SubmissionSaved(state.form.toSubmission())),
    );
  }
}
