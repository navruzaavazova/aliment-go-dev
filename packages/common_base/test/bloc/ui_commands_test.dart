// ignore_for_file: prefer_file_naming_conventions, стабы блоков живут в файле теста
import 'package:common_base/bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Command extends UiCommand {
  const _Command(this.id);

  final int id;
}

class _Bloc extends BaseBloc<int, int> with UiCommands<_Command> {
  _Bloc() : super(0) {
    on<int>((event, emit) => addUiCommand(_Command(event)));
  }

  /// Так команду шлёт обработчик, чей запрос вернулся уже после закрытия
  /// экрана: событие в блок при этом никто не добавляет.
  // ignore: avoid_public_bloc_methods, стаб теста вызывает защищённый метод
  void sendCommand(int id) => addUiCommand(_Command(id));
}

void main() {
  group('UiCommands', () {
    test('addUiCommand попадает в uiCommandsStream', () async {
      final bloc = _Bloc();
      final first = bloc.uiCommandsStream.first;

      bloc.add(5);

      expect((await first).id, 5);
      await bloc.close();
    });

    test('после close команда теряется, а не роняет блок', () async {
      final bloc = _Bloc();
      await bloc.close();

      // Ответ на запрос, начатый до закрытия экрана: `StateError` отсюда
      // ловить некому — ни `BaseBloc.onError`, ни зона приложения.
      expect(() => bloc.sendCommand(1), returnsNormally);
    });

    test('close закрывает стрим команд', () async {
      final bloc = _Bloc();
      final commands = bloc.uiCommandsStream.toList();

      await bloc.close();

      expect(await commands, isEmpty);
    });
  });

  testWidgets('UiCommandsConsumer отдаёт команды в listener', (tester) async {
    // close() ждёт микротаски, которые FakeAsync без pump не крутит.
    final bloc = _Bloc();
    addTearDown(bloc.close);
    final received = <int>[];

    await tester.pumpWidget(
      UiCommandsConsumer<_Bloc, _Command>(
        bloc: bloc,
        listener: (_, command) => received.add(command.id),
        child: const SizedBox.shrink(),
      ),
    );

    bloc.add(3);
    await tester.pump();

    expect(received, [3]);
  });
}
