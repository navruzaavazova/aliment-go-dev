part of 'situation_bloc.dart';

enum SituationStatus {
  /// Черновик ещё читается: поле пустое, кнопка выключена.
  loading,

  /// Ждём ввода.
  editing,

  /// Запрос в полёте: кнопка крутится, поле не правится.
  submitting,
}

/// Состояние S5.
class SituationState extends Equatable {
  const SituationState({
    this.status = SituationStatus.loading,
    this.text = '',
    this.hints = const {},
    this.caseId,
    this.caseTitle,
    this.previousText,
  });

  final SituationStatus status;

  /// Дело хода; `null` — дело из анкеты ещё не создано (D51).
  final String? caseId;

  /// Имя дела для «Дело · …»; `null` — «Новое дело».
  final String? caseTitle;

  /// Текст поля как есть.
  final String text;

  /// Отмеченные чипсы — текст поля они не меняют (SPEC модуля 04 §3).
  final Set<SituationHint> hints;

  /// Текст прошлого хода — «Прошлая ситуация».
  final String? previousText;

  bool get isSubmitting => status == SituationStatus.submitting;

  /// «Разобрать ситуацию» активна: текста хватает и он в пределе поля.
  bool get canSubmit =>
      status == SituationStatus.editing &&
      SituationLimits.isLongEnough(text) &&
      SituationLimits.fitsField(text);

  /// Серая подсказка под полем: что-то введено, но на разбор не хватает.
  /// Пустое поле — без подсказки (SPEC модуля 04 §3).
  bool get showsShortHint =>
      text.trim().isNotEmpty && !SituationLimits.isLongEnough(text);

  /// «Прошлая ситуация» — только под пустым полем: тогда вопроса «заменить
  /// или дописать» не возникает.
  bool get showsPrevious =>
      previousText != null && text.isEmpty && !isSubmitting;

  SituationState copyWith({
    SituationStatus? status,
    String? text,
    Set<SituationHint>? hints,
    String? caseId,
    String? caseTitle,
  }) => SituationState(
    status: status ?? this.status,
    text: text ?? this.text,
    hints: hints ?? this.hints,
    caseId: caseId ?? this.caseId,
    caseTitle: caseTitle ?? this.caseTitle,
    previousText: previousText,
  );

  @override
  List<Object?> get props => <Object?>[
    status,
    text,
    hints,
    caseId,
    caseTitle,
    previousText,
  ];
}
