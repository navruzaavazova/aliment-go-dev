part of 'parties_bloc.dart';

sealed class PartiesEvent extends BaseEvent {
  const PartiesEvent();
}

/// Правка текстового поля — как есть, с пробелами и недописанной датой.
final class PartiesTextChangedEvent extends PartiesEvent {
  const PartiesTextChangedEvent(this.field, this.text);

  final PartiesField field;
  final String text;

  @override
  List<Object?> get props => <Object?>[field, text];
}

/// «Не знаю» или «Ввести» у даты рождения и фактического адреса должника.
final class PartiesUnknownChangedEvent extends PartiesEvent {
  const PartiesUnknownChangedEvent(this.field, {required this.isUnknown});

  final PartiesField field;
  final bool isUnknown;

  @override
  List<Object?> get props => <Object?>[field, isUnknown];
}

/// «Дальше».
final class PartiesSubmittedEvent extends PartiesEvent {
  const PartiesSubmittedEvent();
}
