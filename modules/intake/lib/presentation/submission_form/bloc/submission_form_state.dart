part of 'submission_form_bloc.dart';

/// Состояние формы подачи: что введено и ошибки последнего «Сохранить».
class SubmissionFormState extends Equatable {
  const SubmissionFormState({
    required this.form,
    required this.isEditing,
    this.errors = const {},
  });

  final SubmissionForm form;

  /// Правка сохранённой подачи — под кнопкой «Удалить подачу».
  final bool isEditing;

  /// Ошибки в порядке полей. Правка поля снимает его ошибку.
  final Map<SubmissionField, IntakeError> errors;

  IntakeError? errorOf(SubmissionField field) => errors[field];

  /// Ошибки без [field] — новой картой: состояние неизменяемое.
  Map<SubmissionField, IntakeError> without(SubmissionField field) =>
      {...errors}..remove(field);

  SubmissionFormState copyWith({
    SubmissionForm? form,
    Map<SubmissionField, IntakeError>? errors,
  }) => SubmissionFormState(
    form: form ?? this.form,
    isEditing: isEditing,
    errors: errors ?? this.errors,
  );

  @override
  List<Object?> get props => [form, isEditing, errors];
}
