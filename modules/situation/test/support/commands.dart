import 'package:common_base/bloc.dart';

/// Подписка на команды блока до первого события: команды broadcast-стрима,
/// отправленные без слушателя, теряются. Список наполняется, пока блок жив.
List<T> recordCommands<T extends UiCommand>(UiCommands<T> bloc) {
  final commands = <T>[];
  bloc.uiCommandsStream.listen(commands.add);

  return commands;
}
