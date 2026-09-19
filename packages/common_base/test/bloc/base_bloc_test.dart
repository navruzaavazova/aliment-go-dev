// ignore_for_file: prefer_file_naming_conventions, стабы блоков живут в файле теста
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowEvent {
  const _ThrowEvent(this.error);

  final Object error;
}

class _ThrowingBloc extends BaseBloc<_ThrowEvent, int> {
  _ThrowingBloc() : super(0) {
    // ignore: only_throw_errors, тест намеренно бросает произвольный Object
    on<_ThrowEvent>((event, emit) => throw event.error);
  }
}

class _ResourceBloc extends BaseBloc<void, int> {
  _ResourceBloc(StreamController<int> controller, Stream<int> stream)
    : super(0) {
    streamControllers.add(controller);
    subscriptions.add(stream.listen((_) {}));
  }
}

void main() {
  group('BaseBloc.onError', () {
    blocTest<_ThrowingBloc, int>(
      'AppFailure из обработчика пробрасывается как есть',
      build: _ThrowingBloc.new,
      act: (bloc) => bloc.add(const _ThrowEvent(MapFailure())),
      errors: () => [const MapFailure()],
    );

    blocTest<_ThrowingBloc, int>(
      'прочие ошибки → UnhandledFailure',
      build: _ThrowingBloc.new,
      act: (bloc) => bloc.add(_ThrowEvent(StateError('boom'))),
      errors: () => [
        isA<UnhandledFailure>().having(
          (f) => f.error,
          'error',
          isA<StateError>(),
        ),
      ],
    );
  });

  test('close() отменяет подписки и закрывает контроллеры', () async {
    // ignore: close_sinks, контроллер закрывает bloc.close() — это и проверяется
    final controller = StreamController<int>();
    var cancelled = false;
    final source = StreamController<int>(onCancel: () => cancelled = true);
    final bloc = _ResourceBloc(controller, source.stream);

    await bloc.close();

    expect(controller.isClosed, isTrue);
    expect(cancelled, isTrue);
    await source.close();
  });
}
