part of 'children_bloc.dart';

sealed class ChildrenEvent extends BaseEvent {
  const ChildrenEvent();
}

final class ChildrenNameChangedEvent extends ChildrenEvent {
  const ChildrenNameChangedEvent(this.childId, this.text);

  final int childId;
  final String text;

  @override
  List<Object?> get props => <Object?>[childId, text];
}

final class ChildrenBirthDateChangedEvent extends ChildrenEvent {
  const ChildrenBirthDateChangedEvent(this.childId, this.text);

  final int childId;
  final String text;

  @override
  List<Object?> get props => <Object?>[childId, text];
}

/// «Добавить ребёнка».
final class ChildrenAddedEvent extends ChildrenEvent {
  const ChildrenAddedEvent();
}

/// Корзина в карточке.
final class ChildrenRemovedEvent extends ChildrenEvent {
  const ChildrenRemovedEvent(this.childId);

  final int childId;

  @override
  List<Object?> get props => <Object?>[childId];
}

/// «Дальше».
final class ChildrenSubmittedEvent extends ChildrenEvent {
  const ChildrenSubmittedEvent();
}
