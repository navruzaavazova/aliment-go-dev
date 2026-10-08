part of 'submission_form_bloc.dart';

/// Состояние формы подачи: что введено и ошибки последнего «Сохранить».
class SubmissionFormState extends Equatable {
  const SubmissionFormState({
    required this.form,
    required this.isEditing,
    this.plan,
    this.errors = const {},
    this.rejectedTexts = const {},
    this.dueDate,
    this.isSaving = false,
  });

  final SubmissionForm form;

  /// Правка сохранённой подачи — под кнопкой «Удалить подачу».
  final bool isEditing;

  /// Отметка из плана: шаг, срок, дело; `null` — из анкеты.
  final SubmissionPlanContext? plan;

  /// Ошибки в порядке полей. Правка поля снимает его ошибку.
  final Map<SubmissionField, IntakeError> errors;

  /// Тексты `422` у полей с [IntakeError.rejected]; нет текста — общий.
  final Map<SubmissionField, String> rejectedTexts;

  /// «Ответ ждём до D» — только из плана, по сроку шага `working_days`
  /// от вручения (D62); иначе `null`, подписи нет.
  final DateTime? dueDate;

  /// Подача пишется в дело: кнопка в загрузке, поля и «назад» не действуют.
  final bool isSaving;

  bool get isFromPlan => plan != null;

  IntakeError? errorOf(SubmissionField field) => errors[field];

  /// Ошибки без [field] — новой картой: состояние неизменяемое.
  Map<SubmissionField, IntakeError> without(SubmissionField field) =>
      {...errors}..remove(field);

  SubmissionFormState copyWith({
    SubmissionForm? form,
    Map<SubmissionField, IntakeError>? errors,
    Map<SubmissionField, String>? rejectedTexts,
    DateTime? Function()? dueDate,
    bool? isSaving,
  }) {
    final nextErrors = errors ?? this.errors;

    return SubmissionFormState(
      form: form ?? this.form,
      isEditing: isEditing,
      plan: plan,
      errors: nextErrors,
      // Текст сервера живёт, пока у поля его ошибка.
      rejectedTexts: {
        for (final MapEntry(key: field, value: text)
            in (rejectedTexts ?? this.rejectedTexts).entries)
          if (nextErrors[field] == IntakeError.rejected) field: text,
      },
      dueDate: dueDate == null ? this.dueDate : dueDate(),
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [
    form,
    isEditing,
    plan,
    errors,
    rejectedTexts,
    dueDate,
    isSaving,
  ];
}
