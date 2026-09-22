part of 'situation_bloc.dart';

sealed class SituationEvent extends BaseEvent {
  const SituationEvent();
}

/// Экран открыт — прочитать черновик дела.
final class SituationStartedEvent extends SituationEvent {
  const SituationStartedEvent();
}

/// Текст поля изменился.
final class SituationTextChangedEvent extends SituationEvent {
  const SituationTextChangedEvent(this.text);

  final String text;
}

/// Чипса нажата — отметить или снять.
final class SituationHintToggledEvent extends SituationEvent {
  const SituationHintToggledEvent(this.hint);

  final SituationHint hint;
}

/// «Прошлая ситуация» — подставить текст прошлого хода в пустое поле.
final class SituationPreviousInsertedEvent extends SituationEvent {
  const SituationPreviousInsertedEvent();
}

/// «Разобрать ситуацию».
final class SituationSubmittedEvent extends SituationEvent {
  const SituationSubmittedEvent();
}

/// Дело из анкеты появилось — например, фоновый перенос после входа (D51).
final class SituationCaseCreatedEvent extends SituationEvent {
  const SituationCaseCreatedEvent(this.caseRef);

  final CaseRef caseRef;
}
