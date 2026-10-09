part of 'submission_form_bloc.dart';

/// Состояние формы подачи: что введено и ошибки последнего «Сохранить».
class SubmissionFormState extends Equatable {
  const SubmissionFormState({
    required this.form,
    required this.source,
    this.errors = const {},
    this.rejectedTexts = const {},
    this.dueCaption,
    this.isSaving = false,
  });

  final SubmissionForm form;

  /// Откуда открыта форма — от него шапка, документ, блок ответа и запись.
  final SubmissionFormSource source;

  /// Ошибки в порядке полей. Правка поля снимает его ошибку.
  final Map<SubmissionField, IntakeError> errors;

  /// Тексты `422` у полей с [IntakeError.rejected]; нет текста — общий.
  final Map<SubmissionField, String> rejectedTexts;

  /// Подпись срока: из плана — по сроку шага, в правке из «Мои подачи» —
  /// из трека (D62, D63); `null` — подписи нет.
  final SubmissionDueCaption? dueCaption;

  /// Подача пишется в дело или удаляется: кнопка в загрузке, поля
  /// и «назад» не действуют.
  final bool isSaving;

  /// Правка сохранённой подачи — под кнопкой «Удалить подачу».
  bool get isEditing =>
      source is IntakeEditSource || source is CaseEditSource;

  /// Отметка из плана: шаг, срок, дело; `null` — не из плана.
  SubmissionPlanContext? get plan => switch (source) {
    PlanMarkSource(:final plan) => plan,
    _ => null,
  };

  bool get isFromPlan => source is PlanMarkSource;

  /// Из «Мои подачи» — новая или правка.
  bool get isFromCase => source is CaseCreateSource || source is CaseEditSource;

  IntakeError? errorOf(SubmissionField field) => errors[field];

  /// Ошибки без [field] — новой картой: состояние неизменяемое.
  Map<SubmissionField, IntakeError> without(SubmissionField field) =>
      {...errors}..remove(field);

  SubmissionFormState copyWith({
    SubmissionForm? form,
    Map<SubmissionField, IntakeError>? errors,
    Map<SubmissionField, String>? rejectedTexts,
    SubmissionDueCaption? Function()? dueCaption,
    bool? isSaving,
  }) {
    final nextErrors = errors ?? this.errors;

    return SubmissionFormState(
      form: form ?? this.form,
      source: source,
      errors: nextErrors,
      // Текст сервера живёт, пока у поля его ошибка.
      rejectedTexts: {
        for (final MapEntry(key: field, value: text)
            in (rejectedTexts ?? this.rejectedTexts).entries)
          if (nextErrors[field] == IntakeError.rejected) field: text,
      },
      dueCaption: dueCaption == null ? this.dueCaption : dueCaption(),
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [
    form,
    source,
    errors,
    rejectedTexts,
    dueCaption,
    isSaving,
  ];
}
