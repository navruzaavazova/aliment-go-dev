part of 'rename_case_bloc.dart';

sealed class RenameCaseEvent extends BaseEvent {
  const RenameCaseEvent();
}

final class RenameCaseTextChanged extends RenameCaseEvent {
  const RenameCaseTextChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// «Сохранить».
final class RenameCaseSaved extends RenameCaseEvent {
  const RenameCaseSaved();
}

/// «Вернуть название из плана».
final class RenameCaseRestored extends RenameCaseEvent {
  const RenameCaseRestored();
}
