part of 'submissions_bloc.dart';

sealed class SubmissionsEvent extends BaseEvent {
  const SubmissionsEvent();
}

/// Шаг открыт — подтянуть названия документов подач.
final class SubmissionsStartedEvent extends SubmissionsEvent {
  const SubmissionsStartedEvent();
}

/// Форма подачи закончилась итогом. [index] — строка правки; `null` —
/// новая подача.
final class SubmissionsFormFinishedEvent extends SubmissionsEvent {
  const SubmissionsFormFinishedEvent({required this.result, this.index});

  final SubmissionFormResult result;
  final int? index;

  @override
  List<Object?> get props => <Object?>[result, index];
}

/// Липкая кнопка: сохранить шаг и к S5.
final class SubmissionsSubmittedEvent extends SubmissionsEvent {
  const SubmissionsSubmittedEvent();
}
