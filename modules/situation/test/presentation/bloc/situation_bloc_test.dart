import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/failures/case_not_created_failure.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/presentation/bloc/situation_bloc.dart';
import 'package:situation/presentation/situation_args.dart';

import '../../support/commands.dart';
import '../../support/situation_mocks.dart';

void main() {
  late SituationMocks mocks;

  const caseId = 'case-1';
  const previous =
      'Пристав не отвечает на жалобы полгода.\n\n1. Пристав бездействует';
  String text(int length) => List<String>.filled(length, 'а').join();
  final enough = text(40);

  setUpAll(
    () => registerFallbackValue(
      const SituationInput(caseId: caseId, text: '', hints: {}),
    ),
  );

  setUp(() {
    mocks = SituationMocks();
    when(() => mocks.readDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, SituationDraft?>.success(null),
    );
    when(() => mocks.saveDraft(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.attachDraft(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
  });

  tearDown(() => mocks.pendingCase.dispose());

  SituationBloc build({
    String? previousText,
    String? disputedAssumption,
    bool isPending = false,
    Duration draftDelay = const Duration(days: 1),
  }) => SituationBloc(
    args: isPending
        ? const SituationArgs.pending()
        : SituationArgs.existing(
            caseId: caseId,
            caseTitle: 'Дело',
            previousText: previousText,
            disputedAssumption: disputedAssumption,
          ),
    readDraft: mocks.readDraft,
    saveDraft: mocks.saveDraft,
    attachDraft: mocks.attachDraft,
    submit: mocks.submit,
    pendingCase: mocks.pendingCase,
    // Таймер дебаунса в тестах не срабатывает сам: реальные миллисекунды
    // под нагрузкой прогона флакают. Паузу проверяет тест в `fakeAsync`.
    draftDelay: draftDelay,
  );

  Future<SituationBloc> started({
    String? previousText,
    String? disputedAssumption,
    bool isPending = false,
  }) async {
    final bloc = build(
      previousText: previousText,
      disputedAssumption: disputedAssumption,
      isPending: isPending,
    )..add(const SituationStartedEvent());
    await pumpEventQueue();

    return bloc;
  }

  Future<void> type(SituationBloc bloc, String value) async {
    bloc.add(SituationTextChangedEvent(value));
    await pumpEventQueue();
  }

  void whenSubmit(Result<AppFailure, SubmitOutcome> result) =>
      when(() => mocks.submit(any())).thenAnswer((_) async => result);

  group('Пороги кнопки и подсказка', () {
    for (final (int length, bool canSubmit, bool hint) in <(int, bool, bool)>[
      (0, false, false),
      (1, false, true),
      (39, false, true),
      (40, true, false),
      (2000, true, false),
      (2001, false, false),
    ]) {
      test('$length символов: кнопка $canSubmit, подсказка $hint', () async {
        final bloc = await started();

        await type(bloc, text(length));

        expect(bloc.state.canSubmit, canSubmit);
        expect(bloc.state.showsShortHint, hint);
        await bloc.close();
      });
    }

    test('одни пробелы — не текст: ни кнопки, ни подсказки', () async {
      final bloc = await started();

      await type(bloc, text(0).padLeft(50));

      expect(bloc.state.canSubmit, isFalse);
      expect(bloc.state.showsShortHint, isFalse);
      await bloc.close();
    });

    test('пока читается черновик, кнопка выключена', () {
      final bloc = build();

      expect(bloc.state.status, SituationStatus.loading);
      expect(bloc.state.canSubmit, isFalse);
    });
  });

  group('Черновик', () {
    test('на входе — текст в поле и чипсы из черновика', () async {
      when(() => mocks.readDraft(caseId)).thenAnswer(
        (_) async => Result<AppFailure, SituationDraft?>.success(
          SituationDraft(
            text: enough,
            hints: const {SituationHint.hidesIncome},
          ),
        ),
      );
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const SituationStartedEvent());
      await pumpEventQueue();

      expect(bloc.state.text, enough);
      expect(bloc.state.hints, {SituationHint.hidesIncome});
      expect(bloc.state.canSubmit, isTrue);
      expect((commands.single as SituationSetTextCommand).text, enough);
      await bloc.close();
    });

    test('ввод пишется одним разом после паузы', () {
      fakeAsync((async) {
        final bloc = build(draftDelay: SituationBloc.draftDelay)
          ..add(const SituationStartedEvent())
          ..add(const SituationTextChangedEvent('При'))
          ..add(const SituationTextChangedEvent('Пристав'))
          ..add(const SituationHintToggledEvent(SituationHint.debtorHiding));
        async
          ..flushMicrotasks()
          ..elapse(SituationBloc.draftDelay - const Duration(milliseconds: 1));
        verifyNever(() => mocks.saveDraft(any()));

        async.elapse(const Duration(milliseconds: 1));

        final saved =
            verify(() => mocks.saveDraft(captureAny())).captured.single
                as SituationInput;
        expect(saved.text, 'Пристав');
        expect(saved.hints, {SituationHint.debtorHiding});
        unawaited(bloc.close());
        async.flushMicrotasks();
        // Записанное не пишется второй раз при закрытии.
        verifyNever(() => mocks.saveDraft(any()));
      });
    });

    test('ушли раньше паузы — ввод дописывается при закрытии', () async {
      final bloc = await started();

      await type(bloc, 'Пристав');
      await bloc.close();

      verify(() => mocks.saveDraft(any())).called(1);
    });

    test('ничего не меняли — при закрытии не пишем', () async {
      final bloc = await started();

      await bloc.close();

      verifyNever(() => mocks.saveDraft(any()));
    });
  });

  group('Чипсы', () {
    test('ни одна не отмечена; нажатие отмечает и снимает', () async {
      final bloc = await started();
      expect(bloc.state.hints, isEmpty);

      bloc.add(const SituationHintToggledEvent(SituationHint.notInitiated));
      await pumpEventQueue();
      expect(bloc.state.hints, {SituationHint.notInitiated});

      bloc.add(const SituationHintToggledEvent(SituationHint.notInitiated));
      await pumpEventQueue();
      expect(bloc.state.hints, isEmpty);
      await bloc.close();
    });

    test('текст поля чипсы не меняют', () async {
      final bloc = await started();
      await type(bloc, 'Пристав');

      bloc.add(const SituationHintToggledEvent(SituationHint.bailiffInactive));
      await pumpEventQueue();

      expect(bloc.state.text, 'Пристав');
      await bloc.close();
    });
  });

  group('Вход с S8 (D58)', () {
    const assumption = 'Исходим из того, что должник не работает официально.';
    const correction = 'Неверно: $assumption';

    void whenDraft(SituationDraft draft) => when(() => mocks.readDraft(caseId))
        .thenAnswer(
          (_) async => Result<AppFailure, SituationDraft?>.success(draft),
        );

    Future<(SituationBloc, List<SituationCommand>)> enter({
      String? previousText,
      String? disputedAssumption,
    }) async {
      final bloc = build(
        previousText: previousText,
        disputedAssumption: disputedAssumption,
      );
      final commands = recordCommands(bloc);
      bloc.add(const SituationStartedEvent());
      await pumpEventQueue();

      return (bloc, commands);
    }

    test('черновика нет — прошлый текст в поле, чипсы не отмечены', () async {
      final (bloc, commands) = await enter(previousText: previous);

      expect(bloc.state.text, previous);
      expect(bloc.state.hints, isEmpty);
      expect(bloc.state.canSubmit, isTrue);
      expect((commands.single as SituationSetTextCommand).text, previous);
      await bloc.close();
    });

    test('черновик важнее прошлого текста — с его чипсами', () async {
      whenDraft(
        SituationDraft(text: enough, hints: const {SituationHint.hidesIncome}),
      );

      final (bloc, commands) = await enter(previousText: previous);

      expect(bloc.state.text, enough);
      expect(bloc.state.hints, {SituationHint.hidesIncome});
      expect((commands.single as SituationSetTextCommand).text, enough);
      await bloc.close();
    });

    test('«Это не так» — строка к прошлому тексту', () async {
      final (bloc, commands) = await enter(
        previousText: previous,
        disputedAssumption: assumption,
      );

      expect(bloc.state.text, '$previous\n\n$correction');
      expect(
        (commands.single as SituationSetTextCommand).text,
        '$previous\n\n$correction',
      );
      await bloc.close();
    });

    test('«Это не так» — строка к черновику', () async {
      whenDraft(SituationDraft(text: enough));

      final (bloc, _) = await enter(
        previousText: previous,
        disputedAssumption: assumption,
      );

      expect(bloc.state.text, '$enough\n\n$correction');
      await bloc.close();
    });

    test('«Это не так» без текста — в поле одна строка', () async {
      final (bloc, _) = await enter(disputedAssumption: assumption);

      expect(bloc.state.text, correction);
      // 40 символов набралось — сама строка уже описание.
      expect(bloc.state.canSubmit, isTrue);
      await bloc.close();
    });

    test('строка уже есть в черновике — не дублируется', () async {
      whenDraft(SituationDraft(text: '$enough\n\n$correction\nРаботает.'));

      final (bloc, _) = await enter(
        previousText: previous,
        disputedAssumption: assumption,
      );

      expect(bloc.state.text, '$enough\n\n$correction\nРаботает.');
      await bloc.close();
    });

    test('ни черновика, ни прошлого текста — поле пустое', () async {
      final (bloc, commands) = await enter();

      expect(bloc.state.text, isEmpty);
      expect(commands, isEmpty);
      await bloc.close();
    });

    test('предзаполнение без ввода черновик не пишет', () async {
      final (bloc, _) = await enter(
        previousText: previous,
        disputedAssumption: assumption,
      );

      await bloc.close();

      verifyNever(() => mocks.saveDraft(any()));
    });

    test('ввод после предзаполнения — пишется весь текст', () async {
      final (bloc, _) = await enter(
        previousText: previous,
        disputedAssumption: assumption,
      );

      await type(bloc, '${bloc.state.text} Работает на заводе.');
      await bloc.close();

      final saved =
          verify(() => mocks.saveDraft(captureAny())).captured.single
              as SituationInput;
      expect(saved.text, '$previous\n\n$correction Работает на заводе.');
    });

    test('прошлый текст длиннее 2000 — кнопка выключена', () async {
      final (bloc, _) = await enter(previousText: text(2001));

      expect(bloc.state.text, text(2001));
      expect(bloc.state.canSubmit, isFalse);
      await bloc.close();
    });

    test('человек уже печатает — его ввод не перетираем', () async {
      final read = Completer<Result<AppFailure, SituationDraft?>>();
      when(() => mocks.readDraft(caseId)).thenAnswer((_) => read.future);
      final bloc = build(previousText: previous)
        ..add(const SituationStartedEvent())
        ..add(const SituationTextChangedEvent('Пристав'));
      await pumpEventQueue();

      read.complete(const Result.success(null));
      await pumpEventQueue();

      expect(bloc.state.text, 'Пристав');
      expect(bloc.state.status, SituationStatus.editing);
      await bloc.close();
    });
  });

  group('Разобрать ситуацию', () {
    Future<(SituationBloc, List<SituationCommand>)> submit() async {
      final bloc = await started();
      final commands = recordCommands(bloc);
      await type(bloc, enough);
      bloc.add(const SituationSubmittedEvent());
      await pumpEventQueue();

      return (bloc, commands);
    }

    test('короткий текст — запроса нет', () async {
      final bloc = await started();
      await type(bloc, text(39));

      bloc.add(const SituationSubmittedEvent());
      await pumpEventQueue();

      verifyNever(() => mocks.submit(any()));
      await bloc.close();
    });

    test('ход принят — к ожиданию, кнопка остаётся крутиться', () async {
      whenSubmit(
        const Result.success(
          SubmitAccepted(caseId: 'case-1', turnId: 'turn-1'),
        ),
      );

      final (bloc, commands) = await submit();

      final command = commands.single as SituationOpenTurnCommand;
      expect(command.caseId, caseId);
      expect(command.turnId, 'turn-1');
      expect(bloc.state.isSubmitting, isTrue);
      await bloc.close();
      // Черновик уже стёрт use case'ом — закрытие его не воскрешает.
      verifyNever(() => mocks.saveDraft(any()));
    });

    test('ход уже идёт — к нему', () async {
      whenSubmit(
        const Result.success(
          SubmitTurnInProgress(caseId: 'case-1', turnId: 'turn-0'),
        ),
      );

      final (bloc, commands) = await submit();

      expect((commands.single as SituationOpenTurnCommand).turnId, 'turn-0');
      await bloc.close();
    });

    test('сессии нет — стена, экран снова редактируется', () async {
      whenSubmit(const Result.success(SubmitNeedsAccount()));

      final (bloc, commands) = await submit();

      expect(commands.single, isA<SituationShowAccountWallCommand>());
      expect(bloc.state.status, SituationStatus.editing);
      expect(bloc.state.text, enough);
      await bloc.close();
    });

    test('нет сети — тост, текст на месте', () async {
      whenSubmit(const Result.failure(NoConnectionFailure()));

      final (bloc, commands) = await submit();

      expect(commands.single, isA<SituationNoConnectionCommand>());
      expect(bloc.state.canSubmit, isTrue);
      await bloc.close();
    });

    test('409 case_archived — тост и к делу (Д-112)', () async {
      whenSubmit(const Result.failure(CaseArchivedFailure()));

      final (bloc, commands) = await submit();

      expect(
        commands.single,
        isA<SituationCaseArchivedCommand>().having(
          (c) => c.caseId,
          'caseId',
          caseId,
        ),
      );
      await bloc.close();
    });

    test('422 и прочее — «Что-то пошло не так»', () async {
      whenSubmit(const Result.failure(NetworkInfraFailure(statusCode: 500)));

      final (bloc, commands) = await submit();

      expect(commands.single, isA<SituationSomethingWentWrongCommand>());
      await bloc.close();
    });

    test('401 — без тоста: на вход уводит конец сессии', () async {
      whenSubmit(const Result.failure(UnauthorizedFailure(statusCode: 401)));

      final (bloc, commands) = await submit();

      expect(commands, isEmpty);
      await bloc.close();
    });

    test('в полёте ввод и повторное нажатие не проходят', () async {
      final response = Completer<Result<AppFailure, SubmitOutcome>>();
      when(() => mocks.submit(any())).thenAnswer((_) => response.future);
      final bloc = await started();
      await type(bloc, enough);

      bloc
        ..add(const SituationSubmittedEvent())
        ..add(const SituationSubmittedEvent());
      await pumpEventQueue();
      await type(bloc, 'другое');

      expect(bloc.state.text, enough);
      response.complete(
        const Result.success(
          SubmitAccepted(caseId: 'case-1', turnId: 'turn-1'),
        ),
      );
      await pumpEventQueue();
      verify(() => mocks.submit(any())).called(1);
      await bloc.close();
    });
  });

  group('Дело из анкеты (D51)', () {
    const created = CaseRef(id: 'case-9', title: 'Иванов П. А.');

    test('дела нет — шапки нет, черновик под служебным ключом', () async {
      final bloc = await started(isPending: true);

      expect(bloc.state.caseId, isNull);
      expect(bloc.state.caseTitle, isNull);
      verify(() => mocks.readDraft(SituationDraftRepository.pendingKey))
          .called(1);
      verifyNever(() => mocks.attachDraft(any()));
      await bloc.close();
    });

    test('дело уже есть — его имя, черновик переходит к нему', () async {
      mocks.pendingCase.existing = created;

      final bloc = await started(isPending: true);

      expect(bloc.state.caseId, created.id);
      expect(bloc.state.caseTitle, created.title);
      verifyInOrder(<void Function()>[
        () => mocks.attachDraft(created.id),
        () => mocks.readDraft(created.id),
      ]);
      await bloc.close();
    });

    test('дело появилось позже — шапка и черновик у дела', () async {
      final bloc = await started(isPending: true);

      mocks.pendingCase.announce(created);
      await pumpEventQueue();
      await type(bloc, enough);
      await bloc.close();

      expect(bloc.state.caseTitle, created.title);
      verify(() => mocks.attachDraft(created.id)).called(1);
      final saved =
          verify(() => mocks.saveDraft(captureAny())).captured.last
              as SituationInput;
      expect(saved.caseId, created.id);
    });

    test('по готовому делу событий создания не слушает', () async {
      final bloc = await started();

      mocks.pendingCase.announce(created);
      await pumpEventQueue();

      expect(bloc.state.caseId, caseId);
      verifyNever(() => mocks.attachDraft(any()));
      await bloc.close();
    });

    test('ход принят по только что созданному делу — S6 этого дела', () async {
      whenSubmit(
        const Result.success(
          SubmitAccepted(caseId: 'case-9', turnId: 'turn-1'),
        ),
      );
      final bloc = await started(isPending: true);
      final commands = recordCommands(bloc);
      await type(bloc, enough);

      bloc.add(const SituationSubmittedEvent());
      await pumpEventQueue();

      final command = commands.single as SituationOpenTurnCommand;
      expect(command.caseId, 'case-9');
      await bloc.close();
    });

    test('дело не создалось — «Что-то пошло не так», текст на месте', () async {
      whenSubmit(
        const Result.failure(CaseNotCreatedFailure(message: 'server')),
      );
      final bloc = await started(isPending: true);
      final commands = recordCommands(bloc);
      await type(bloc, enough);

      bloc.add(const SituationSubmittedEvent());
      await pumpEventQueue();

      expect(commands.single, isA<SituationSomethingWentWrongCommand>());
      expect(bloc.state.text, enough);
      expect(bloc.state.status, SituationStatus.editing);
      await bloc.close();
    });
  });
}
