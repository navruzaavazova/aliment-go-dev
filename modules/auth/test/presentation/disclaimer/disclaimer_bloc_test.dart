import 'dart:async';

import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/mocks.dart';

void main() {
  late MockAcceptDisclaimerUseCase accept;
  late List<DisclaimerCommand> commands;

  const ready = DisclaimerState(
    understandsNotLawyer: true,
    isAdultClaimant: true,
  );

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() => accept = MockAcceptDisclaimerUseCase());

  DisclaimerBloc build() => DisclaimerBloc(acceptDisclaimer: accept);

  group('отметки', () {
    blocTest<DisclaimerBloc, DisclaimerState>(
      'кнопка активна только при обеих отметках',
      build: build,
      act: (bloc) => bloc
        ..add(
          const DisclaimerCheckToggledEvent(
            DisclaimerCheck.notLawyer,
            isChecked: true,
          ),
        )
        ..add(
          const DisclaimerCheckToggledEvent(
            DisclaimerCheck.adultClaimant,
            isChecked: true,
          ),
        )
        ..add(
          const DisclaimerCheckToggledEvent(
            DisclaimerCheck.notLawyer,
            isChecked: false,
          ),
        ),
      expect: () => const <DisclaimerState>[
        DisclaimerState(understandsNotLawyer: true),
        ready,
        DisclaimerState(isAdultClaimant: true),
      ],
    );

    test('canAccept — обе отметки и не в полёте', () {
      expect(const DisclaimerState().canAccept, isFalse);
      expect(ready.canAccept, isTrue);
      expect(
        ready.copyWith(accepting: DisclaimerExit.proceed).canAccept,
        isFalse,
      );
    });
  });

  group('принять', () {
    blocTest<DisclaimerBloc, DisclaimerState>(
      'без обеих отметок ничего не делает',
      build: build,
      act: (bloc) => bloc.add(const DisclaimerAcceptedEvent()),
      expect: () => const <DisclaimerState>[],
      verify: (_) => verifyNever(() => accept(any())),
    );

    blocTest<DisclaimerBloc, DisclaimerState>(
      'успех: загрузка и команда дальше — кнопка остаётся в загрузке',
      setUp: () =>
          when(() => accept(any()))
              .thenAnswer((_) async => const Result.success(true)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const DisclaimerAcceptedEvent());
      },
      expect: () => <DisclaimerState>[
        ready.copyWith(accepting: DisclaimerExit.proceed),
      ],
      verify: (_) => expect(commands, <Matcher>[
        isA<DisclaimerDoneCommand>().having(
          (c) => c.isFirstConsent,
          'isFirstConsent',
          isTrue,
        ),
      ]),
    );

    blocTest<DisclaimerBloc, DisclaimerState>(
      'повторное согласие (новая версия текста) — не первое',
      setUp: () =>
          when(() => accept(any()))
              .thenAnswer((_) async => const Result.success(false)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const DisclaimerAcceptedEvent());
      },
      verify: (_) => expect(commands, <Matcher>[
        isA<DisclaimerDoneCommand>().having(
          (c) => c.isFirstConsent,
          'isFirstConsent',
          isFalse,
        ),
      ]),
    );

    blocTest<DisclaimerBloc, DisclaimerState>(
      'не записалось: кнопка снова активна и тост',
      setUp: () => when(() => accept(any())).thenAnswer(
        (_) async => Result.failure(
          UnhandledFailure(Exception('prefs'), StackTrace.empty),
        ),
      ),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const DisclaimerAcceptedEvent());
      },
      expect: () => <DisclaimerState>[
        ready.copyWith(accepting: DisclaimerExit.proceed),
        ready,
      ],
      verify: (_) =>
          expect(commands, <Matcher>[isA<DisclaimerNotSavedCommand>()]),
    );

    blocTest<DisclaimerBloc, DisclaimerState>(
      'двойной тап, пока согласие пишется, — одна запись',
      setUp: () {
        final pending = Completer<Result<AppFailure, bool>>();
        when(() => accept(any())).thenAnswer((_) => pending.future);
        addTearDown(() => pending.complete(const Result.success(true)));
      },
      build: build,
      seed: () => ready,
      act: (bloc) async {
        bloc.add(const DisclaimerAcceptedEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const DisclaimerAcceptedEvent());
      },
      expect: () => <DisclaimerState>[
        ready.copyWith(accepting: DisclaimerExit.proceed),
      ],
      verify: (_) => verify(() => accept(any())).called(1),
    );
  });

  group('У меня уже есть аккаунт (D51)', () {
    blocTest<DisclaimerBloc, DisclaimerState>(
      'без обеих отметок ничего не делает',
      build: build,
      act: (bloc) => bloc.add(const DisclaimerLoginRequestedEvent()),
      expect: () => const <DisclaimerState>[],
      verify: (_) => verifyNever(() => accept(any())),
    );

    blocTest<DisclaimerBloc, DisclaimerState>(
      'согласие записано — на вход, крутится своя кнопка',
      setUp: () =>
          when(() => accept(any()))
              .thenAnswer((_) async => const Result.success(true)),
      build: build,
      seed: () => ready,
      act: (bloc) {
        commands = recordCommands(bloc);
        bloc.add(const DisclaimerLoginRequestedEvent());
      },
      expect: () => <DisclaimerState>[
        ready.copyWith(accepting: DisclaimerExit.login),
      ],
      verify: (_) => expect(commands, <Matcher>[isA<DisclaimerLoginCommand>()]),
    );
  });
}
