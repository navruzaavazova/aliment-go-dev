import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/presentation/situation_dialogs.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/situation_harness.dart';

void main() {
  late SituationHarness harness;

  setUp(() async => harness = await SituationHarness.setUp());

  void whenDraft(String text) => when(() => harness.mocks.readDraft(any()))
      .thenAnswer(
        (_) async => Result<AppFailure, SituationDraft?>.success(
          SituationDraft(text: text),
        ),
      );

  const situation =
      'Пристав за год ничего не сделал, должник не платит алименты.';
  const privacy = 'Имена и адреса не передаются модели — только суть ситуации';
  const shortHint =
      'Опишите ситуацию хотя бы парой предложений — иначе план будет общим';

  AppButton submitButton(WidgetTester tester) => tester.widget<AppButton>(
    find.widgetWithText(AppButton, 'Разобрать ситуацию'),
  );

  Future<void> enter(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  void whenSubmit(Result<AppFailure, SubmitOutcome> result) =>
      when(() => harness.mocks.submit(any())).thenAnswer((_) async => result);

  testWidgets('пусто: тексты макета, кнопка выключена, без подсказки', (
    tester,
  ) async {
    await harness.pump(tester);

    expect(find.text('Опишите ситуацию'), findsOneWidget);
    expect(find.text('Дело · Иванов П. А.'), findsOneWidget);
    expect(
      find.text(
        'Своими словами: что происходит, что делал пристав, что отвечал. '
        'Чем конкретнее, тем точнее план.',
      ),
      findsOneWidget,
    );
    expect(find.text('Добавьте, если подходит'), findsOneWidget);
    expect(find.text('0 / 2000'), findsOneWidget);
    expect(find.text(privacy), findsOneWidget);
    expect(find.text(shortHint), findsNothing);
    expect(submitButton(tester).isEnabled, isFalse);
    // Статус спросила анкета — «Не возбуждено» и «Производство окончено»
    // на S5 не повторяем (D73).
    expect(find.byType(FilterPill), findsNWidgets(3));
    expect(find.text('Не возбуждено'), findsNothing);
    expect(find.text('Производство окончено'), findsNothing);
    expect(
      tester
          .widgetList<FilterPill>(find.byType(FilterPill))
          .where((pill) => pill.selected),
      isEmpty,
    );
    expect(find.text('Прошлая ситуация'), findsNothing);
  });

  testWidgets('производства нет — только поле, без чипс и подписи (D73)', (
    tester,
  ) async {
    await harness.pump(tester, hints: SituationHintSet.none);

    expect(find.byType(FilterPill), findsNothing);
    expect(find.text('Добавьте, если подходит'), findsNothing);
    expect(find.text('0 / 2000'), findsOneWidget);
  });

  testWidgets('статус неизвестен (S2, дело до AG-0034) — все пять чипс', (
    tester,
  ) async {
    await harness.pump(tester, hints: SituationHintSet.all);

    expect(find.byType(FilterPill), findsNWidgets(5));
    expect(find.text('Не возбуждено'), findsOneWidget);
    expect(find.text('Производство окончено'), findsOneWidget);
  });

  testWidgets('чипса из старого черновика, которой нет на экране, — не в ход', (
    tester,
  ) async {
    when(() => harness.mocks.readDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, SituationDraft?>.success(
        SituationDraft(
          text: situation,
          hints: {SituationHint.notInitiated, SituationHint.hidesIncome},
        ),
      ),
    );
    await harness.pump(tester);
    whenSubmit(
      const Result.success(SubmitAccepted(caseId: 'case-1', turnId: 'turn-1')),
    );

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pump();

    final input =
        verify(() => harness.mocks.submit(captureAny())).captured.single
            as SituationInput;
    expect(input.hints, {SituationHint.hidesIncome});
  });

  testWidgets('короткий текст — серая подсказка, от 40 — кнопка', (
    tester,
  ) async {
    await harness.pump(tester);

    await enter(tester, 'Пристав молчит');
    expect(find.text(shortHint), findsOneWidget);
    expect(submitButton(tester).isEnabled, isFalse);

    await enter(tester, situation);
    expect(find.text(shortHint), findsNothing);
    expect(submitButton(tester).isEnabled, isTrue);
  });

  testWidgets('чипса отмечается и не меняет текст поля', (tester) async {
    await harness.pump(tester);
    await enter(tester, situation);

    await tester.tap(find.text('Скрывает доход'));
    await tester.pump();

    expect(
      tester
          .widget<FilterPill>(find.widgetWithText(FilterPill, 'Скрывает доход'))
          .selected,
      isTrue,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      situation,
    );
  });

  testWidgets('тач-зона чипсы и кнопки ≥ 48', (tester) async {
    await harness.pump(tester);

    expect(
      tester.getSize(find.byType(FilterPill).first).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester
          .getSize(find.widgetWithText(AppButton, 'Разобрать ситуацию'))
          .height,
      greaterThanOrEqualTo(48),
    );
  });

  group('Вход с S8 (D58, D72)', () {
    const assumption = 'Исходим из того, что должник не работает официально.';

    TextEditingController? field(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller;

    testWidgets('черновика нет — поле пустое, без «Прошлой ситуации»', (
      tester,
    ) async {
      await harness.pump(tester);

      expect(field(tester)?.text, isEmpty);
      expect(find.text('Дело · Иванов П. А.'), findsOneWidget);
      expect(find.text('Прошлая ситуация'), findsNothing);
      expect(submitButton(tester).isEnabled, isFalse);
    });

    testWidgets('«Это не так» — строка «Неверно» в конце, курсор за ней', (
      tester,
    ) async {
      whenDraft(situation);
      await harness.pump(tester, disputedAssumption: assumption);

      const expected = '$situation\n\nНеверно: $assumption';
      expect(field(tester)?.text, expected);
      expect(
        field(tester)?.selection,
        const TextSelection.collapsed(offset: expected.length),
      );
      expect(find.text('Прошлая ситуация'), findsNothing);
    });

    testWidgets('черновик со строкой длиннее 2000 — кнопка выключена', (
      tester,
    ) async {
      final draft = List<String>.filled(1990, 'а').join();
      final long = '$draft\n\nНеверно: $assumption';
      whenDraft(draft);
      await harness.pump(tester, disputedAssumption: assumption);

      expect(field(tester)?.text, long);
      expect(submitButton(tester).isEnabled, isFalse);
      expect(find.text('${long.length} / 2000'), findsOneWidget);
    });
  });

  testWidgets('черновик на входе — в поле', (tester) async {
    when(() => harness.mocks.readDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, SituationDraft?>.success(
        SituationDraft(text: situation, hints: {SituationHint.debtorHiding}),
      ),
    );

    await harness.pump(tester);

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      situation,
    );
    expect(
      tester
          .widget<FilterPill>(
            find.widgetWithText(FilterPill, 'Должник скрывается'),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('«Разобрать» — ход принят, к ожиданию', (tester) async {
    whenSubmit(
      const Result.success(SubmitAccepted(caseId: 'case-1', turnId: 'turn-1')),
    );
    await harness.pump(tester);
    await enter(tester, situation);

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pump();

    final input =
        verify(() => harness.mocks.submit(captureAny())).captured.single
            as SituationInput;
    expect(input.text, situation);
    expect(harness.router.turns, [(SituationHarness.caseId, 'turn-1')]);
  });

  testWidgets('нет сети — тост, текст на месте', (tester) async {
    whenSubmit(const Result.failure(NoConnectionFailure()));
    await harness.pump(tester);
    await enter(tester, situation);

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      situation,
    );
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('409 case_archived — тост и к делу (Д-112)', (tester) async {
    whenSubmit(const Result.failure(CaseArchivedFailure()));
    await harness.pump(tester);
    await enter(tester, situation);

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pump();
    await tester.pump();

    expect(harness.router.openedCases, [SituationHarness.caseId]);
    expect(harness.router.backCalls, 0);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  group('Стена аккаунта', () {
    Future<void> openWall(WidgetTester tester) async {
      whenSubmit(const Result.success(SubmitNeedsAccount()));
      await harness.pump(tester);
      await enter(tester, situation);
      await tester.tap(find.text('Разобрать ситуацию'));
      await tester.pumpAndSettle();
    }

    testWidgets('тексты и кнопки SPEC §4', (tester) async {
      await openWall(tester);

      expect(find.text('Нужен аккаунт'), findsOneWidget);
      expect(
        find.text(
          'Разбор занимает до 20 секунд, а план и документы останутся в деле '
          '— к ним вы будете возвращаться месяцами. Регистрация займёт '
          'минуту, анкета и описание сохранены.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(AlgIcons.lock), findsOneWidget);
    });

    testWidgets('«Создать аккаунт» и «У меня уже есть аккаунт»', (
      tester,
    ) async {
      await openWall(tester);
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Разобрать ситуацию'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('У меня уже есть аккаунт'));
      await tester.pumpAndSettle();

      expect(harness.router.wallChoices, [
        AccountWallChoice.createAccount,
        AccountWallChoice.haveAccount,
      ]);
    });

    testWidgets('скрим не закрывает, «назад» закрывает — S5 с текстом', (
      tester,
    ) async {
      await openWall(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.text('Нужен аккаунт'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Нужен аккаунт'), findsNothing);
      expect(harness.router.wallChoices, <AccountWallChoice?>[null]);
      expect(harness.router.backCalls, 0);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        situation,
      );
    });

    testWidgets('крестик закрывает без выбора — S5 с текстом', (tester) async {
      await openWall(tester);

      await tester.tap(find.bySemanticsLabel('Закрыть'));
      await tester.pumpAndSettle();

      expect(find.text('Нужен аккаунт'), findsNothing);
      expect(harness.router.wallChoices, <AccountWallChoice?>[null]);
      expect(harness.router.backCalls, 0);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        situation,
      );
    });
  });

  testWidgets('строку приватности клавиатура не закрывает', (tester) async {
    const keyboard = 336.0;
    await harness.pump(tester, keyboard: keyboard);

    final bottom = tester.getBottomLeft(find.text(privacy)).dy;

    expect(bottom, lessThanOrEqualTo(situationSurfaceSize.height - keyboard));
  });

  testWidgets('шапка «назад» — роутер', (tester) async {
    await harness.pump(tester);

    await tester.tap(find.byType(IconCircleButton));
    await tester.pump();

    expect(harness.router.backCalls, 1);
  });

  for (final (String name, Size size, double scale) in <(String, Size, double)>[
    ('360 × 640', const Size(360, 640), 1),
    ('шрифт ×2', situationSurfaceSize, 2),
    ('360 × 640 и шрифт ×2', const Size(360, 640), 2),
  ]) {
    testWidgets('$name — без переполнения', (tester) async {
      whenDraft(situation);
      await harness.pump(tester, surfaceSize: size, textScale: scale);

      expect(tester.takeException(), isNull);
      expect(find.text(privacy), findsOneWidget);
    });
  }

  testWidgets('после анкеты без дела — «Дело · Новое дело», потом имя', (
    tester,
  ) async {
    await harness.pump(tester, isPending: true);

    expect(find.text('Дело · Новое дело'), findsOneWidget);

    harness.mocks.pendingCase.announce(
      const CaseRef(id: 'case-9', title: 'Иванов П. А.'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Дело · Иванов П. А.'), findsOneWidget);
    await harness.mocks.pendingCase.dispose();
  });
}
