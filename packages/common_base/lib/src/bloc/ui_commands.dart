import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

/// Одноразовые команды view-слою мимо state: показать диалог, тост, перейти.
///
/// Стрим broadcast: команды, отправленные до подписки (например, из события,
/// добавленного до появления UiCommandsConsumer в дереве), теряются.
mixin UiCommands<T extends UiCommand> on Closable {
  final StreamController<T> _uiCommandsController =
      StreamController<T>.broadcast();

  Stream<T> get uiCommandsStream => _uiCommandsController.stream;

  /// Команда после закрытия блока молча теряется: экран уже снят, показывать
  /// её некому, а `add` в закрытый контроллер бросил бы `StateError` из
  /// асинхронного ответа, который некому поймать. Так же ведёт себя `emit`
  /// у самого `Bloc` — после закрытия он игнорирует состояние, а не падает.
  @protected
  void addUiCommand(T command) {
    if (_uiCommandsController.isClosed) return;

    _uiCommandsController.add(command);
  }

  @mustCallSuper
  @override
  Future<void> close() async {
    if (!_uiCommandsController.isClosed) await _uiCommandsController.close();

    return super.close();
  }
}

abstract class UiCommand {
  const UiCommand();
}
