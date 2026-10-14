part of 'submission_form_bloc.dart';

sealed class SubmissionFormEvent extends BaseEvent {
  const SubmissionFormEvent();
}

/// «Лично под штамп · Почтой».
final class SubmissionFormChannelChangedEvent extends SubmissionFormEvent {
  const SubmissionFormChannelChangedEvent(this.channel);

  final SubmissionChannel channel;

  @override
  List<Object?> get props => <Object?>[channel];
}

/// Текстовое поле: даты, почтовый идентификатор, номер документа, текст
/// сути (D65).
final class SubmissionFormTextChangedEvent extends SubmissionFormEvent {
  const SubmissionFormTextChangedEvent(this.field, this.text);

  final SubmissionField field;
  final String text;

  @override
  List<Object?> get props => <Object?>[field, text];

  /// Идентификатор и номер — ПДн: в лог только поле.
  @override
  String toString() => 'SubmissionFormTextChangedEvent(${field.name})';
}

/// Чип «Вид ответа»; `null` — повторное нажатие сняло выбор.
final class SubmissionFormDocKindSelectedEvent extends SubmissionFormEvent {
  const SubmissionFormDocKindSelectedEvent(this.kind);

  final ResponseDocKind? kind;

  @override
  List<Object?> get props => <Object?>[kind];
}

/// «Суть ответа» из листа; `null` — сброшена крестиком.
final class SubmissionFormEssenceSelectedEvent extends SubmissionFormEvent {
  const SubmissionFormEssenceSelectedEvent(this.essence);

  final ResponseEssence? essence;

  @override
  List<Object?> get props => <Object?>[essence];
}

/// Строка «ЧТО ПОЛУЧИЛИ В ОТВЕТ».
final class SubmissionFormAnswerSelectedEvent extends SubmissionFormEvent {
  const SubmissionFormAnswerSelectedEvent(this.answer);

  final SubmissionAnswer answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// Документ выбран заново через «Изменить».
final class SubmissionFormDocumentChangedEvent extends SubmissionFormEvent {
  const SubmissionFormDocumentChangedEvent(this.item);

  final CatalogItem item;

  @override
  List<Object?> get props => <Object?>[item];
}

/// «Сохранить подачу».
final class SubmissionFormSaveTappedEvent extends SubmissionFormEvent {
  const SubmissionFormSaveTappedEvent();
}

/// «Назад» в шапке — без сохранения; пока подача пишется, не действует.
final class SubmissionFormBackTappedEvent extends SubmissionFormEvent {
  const SubmissionFormBackTappedEvent();
}

/// «Удалить подачу» — сначала подтверждение.
final class SubmissionFormDeleteTappedEvent extends SubmissionFormEvent {
  const SubmissionFormDeleteTappedEvent();
}

/// «Удалить» в диалоге подтверждения. Из «Мои подачи» — запрос
/// удаления; повтор из тоста — тот же event.
final class SubmissionFormDeleteConfirmedEvent extends SubmissionFormEvent {
  const SubmissionFormDeleteConfirmedEvent();
}
