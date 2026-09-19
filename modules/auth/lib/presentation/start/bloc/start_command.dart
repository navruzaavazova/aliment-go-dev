part of 'start_bloc.dart';

sealed class StartCommand extends UiCommand {
  const StartCommand();
}

/// Решено, куда вести.
final class StartResolvedCommand extends StartCommand {
  const StartResolvedCommand(this.target);

  final StartTarget target;
}
