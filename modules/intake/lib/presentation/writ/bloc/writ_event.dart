part of 'writ_bloc.dart';

sealed class WritEvent extends BaseEvent {
  const WritEvent();
}

/// «Исполнительный лист» или «Судебный приказ».
final class WritTypeChangedEvent extends WritEvent {
  const WritTypeChangedEvent(this.type);

  final WritType type;

  @override
  List<Object?> get props => <Object?>[type];
}

/// Правка текстового поля: кем выдан, дата, номер, сумма, дата начала.
final class WritTextChangedEvent extends WritEvent {
  const WritTextChangedEvent(this.field, this.text);

  final WritField field;
  final String text;

  @override
  List<Object?> get props => <Object?>[field, text];
}

/// Строка «АЛИМЕНТЫ НАЗНАЧЕНЫ».
final class WritKindChangedEvent extends WritEvent {
  const WritKindChangedEvent(this.kind);

  final AlimonyKind kind;

  @override
  List<Object?> get props => <Object?>[kind];
}

/// Чип доли.
final class WritShareChangedEvent extends WritEvent {
  const WritShareChangedEvent(this.share);

  final String share;

  @override
  List<Object?> get props => <Object?>[share];
}

/// «Дальше».
final class WritSubmittedEvent extends WritEvent {
  const WritSubmittedEvent();
}
