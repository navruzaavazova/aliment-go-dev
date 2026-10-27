import 'package:auth/domain/entities/start_target.dart';
import 'package:auth/presentation/start/bloc/start_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/mocks.dart';

void main() {
  late MockResolveStartTargetUseCase resolve;
  late List<StartCommand> commands;

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() => resolve = MockResolveStartTargetUseCase());

  StartBloc build() => StartBloc(resolveStartTarget: resolve);

  for (final target in <StartTarget>[
    StartTarget.disclaimer,
    StartTarget.home,
    const StartSessionExpired(email: 'm.ivanova@mail.ru'),
  ]) {
    blocTest<StartBloc, StartState>(
      'решено: ${target.runtimeType} — команда на переход',
      setUp: () =>
          when(() => resolve(any()))
              .thenAnswer((_) async => Result.success(target)),
      build: build,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const StartRequestedEvent());
      },
      expect: () => const <StartState>[],
      verify: (_) => expect(commands, <Matcher>[
        isA<StartResolvedCommand>().having((c) => c.target, 'target', target),
      ]),
    );
  }

  blocTest<StartBloc, StartState>(
    'не решилось — S0: лишний раз показать дисклеймер безопасно',
    setUp: () => when(() => resolve(any())).thenAnswer(
      (_) async => const Result.failure(CustomFailure(message: 'x')),
    ),
    build: build,
    act: (bloc) {
      commands = recordCommands(bloc);
      bloc.add(const StartRequestedEvent());
    },
    verify: (_) => expect(commands, <Matcher>[
      isA<StartResolvedCommand>().having(
        (c) => c.target,
        'target',
        StartTarget.disclaimer,
      ),
    ]),
  );
}
