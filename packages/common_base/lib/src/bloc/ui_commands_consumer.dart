import 'dart:async';

import 'package:common_base/src/bloc/ui_commands.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef UiCommandsListener<CommandT extends UiCommand> = void Function(
  BuildContext context,
  CommandT command,
);

/// Слушает [UiCommands.uiCommandsStream] блока и отдаёт команды в [listener].
/// Блок берётся из [bloc] или из контекста.
class UiCommandsConsumer<
  BlocT extends UiCommands<CommandT>,
  CommandT extends UiCommand
>
    extends StatefulWidget {
  const UiCommandsConsumer({
    required this.listener,
    required this.child,
    this.bloc,
    super.key,
  });

  final UiCommandsListener<CommandT> listener;
  final Widget child;
  final BlocT? bloc;

  @override
  State<UiCommandsConsumer<BlocT, CommandT>> createState() =>
      _UiCommandsConsumerState<BlocT, CommandT>();
}

class _UiCommandsConsumerState<
  BlocT extends UiCommands<CommandT>,
  CommandT extends UiCommand
>
    extends State<UiCommandsConsumer<BlocT, CommandT>> {
  late final StreamSubscription<CommandT> _subscription;

  @override
  void initState() {
    super.initState();
    final bloc = widget.bloc ?? context.read<BlocT>();
    _subscription = bloc.uiCommandsStream.listen((command) {
      if (mounted) widget.listener(context, command);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
