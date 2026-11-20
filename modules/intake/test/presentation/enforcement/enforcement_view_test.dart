import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  /// S4.4 с выбранным на шаге 1 статусом [status].
  Future<void> pumpWith(
    WidgetTester tester,
    EnforcementStatus status, {
    EnforcementDraft? enforcement,
  }) => harness.pumpEnforcement(
    tester,
    draft: IntakeDraft(
      completedSteps: const {IntakeStep.status},
      enforcement: enforcement ?? EnforcementDraft(status: status),
    ),
  );

  testWidgets('первый вход: шаг 5 из 7, «Возбуждено», поля производства', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);

    expect(find.text('Анкета · шаг 5 из 7'), findsOneWidget);
    expect(find.text('Производство и долг'), findsOneWidget);
    // Статус выбирают на шаге 1 — вкладок статуса на S4.4 нет (D73).
    expect(find.text('Не возбуждено'), findsNothing);
    expect(find.text('Номер ИП'), findsOneWidget);
    expect(find.text('Пристав'), findsOneWidget);
    expect(find.text('Начальник ОСП'), findsOneWidget);
    expect(find.text('Название отдела'), findsOneWidget);
    expect(find.text('Адрес отдела'), findsOneWidget);
    expect(find.text('Дальше'), findsOneWidget);
  });

  testWidgets(
    '«Не возбуждено» + «Нет»: «Найдите ОСП», ОСП с начальником, «О должнике», без долга, шаг 4 из 4 (D84)',
    (tester) async {
      await pumpWith(
        tester,
        EnforcementStatus.notOpened,
        enforcement: const EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
        ),
      );

      expect(find.text('Анкета · шаг 4 из 4'), findsOneWidget);
      expect(find.text('Подача листа'), findsOneWidget);
      // Вопрос о листе — на шаге 1.
      expect(
        find.text('Вы уже направляли исполнительный лист в ОСП?'),
        findsNothing,
      );
      expect(
        find.text('Найдите ОСП по месту жительства должника на сайте ФССП'),
        findsOneWidget,
      );
      expect(find.text('Номер ИП'), findsNothing);
      expect(find.text('Пристав'), findsNothing);
      expect(find.text('Название отдела'), findsOneWidget);
      expect(find.text('Начальник ОСП'), findsOneWidget);
      expect(find.text('Что известно о работе и имуществе'), findsOneWidget);
      expect(find.text('Необязательно'), findsOneWidget);
      expect(find.text('0 / 500'), findsOneWidget);
      expect(find.text('Сумма, ₽'), findsNothing);
      expect(
        find.text('Есть постановление о расчёте задолженности?'),
        findsNothing,
      );
      expect(find.text('К описанию ситуации'), findsOneWidget);
    },
  );

  testWidgets('«Не возбуждено» + «Да»: только способ и дата, шаг 2 из 2', (
    tester,
  ) async {
    await pumpWith(
      tester,
      EnforcementStatus.notOpened,
      enforcement: const EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
      ),
    );

    expect(find.text('Анкета · шаг 2 из 2'), findsOneWidget);
    expect(find.text('Каким способом направляли?'), findsOneWidget);
    expect(
      find.text('Дата получения ваших документов службой судебных приставов'),
      findsOneWidget,
    );
    expect(find.text('Регион'), findsNothing);
    expect(find.text('Название отдела'), findsNothing);
    expect(find.text('Найти ОСП'), findsNothing);
    expect(find.text('Что известно о работе и имуществе'), findsNothing);
    expect(find.text('Сумма, ₽'), findsNothing);
  });

  testWidgets('«Да»: пустые способ и дата по «Дальше» — обе ошибки', (
    tester,
  ) async {
    await pumpWith(
      tester,
      EnforcementStatus.notOpened,
      enforcement: const EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
      ),
    );

    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    expect(find.text('Выберите способ'), findsOneWidget);
    expect(
      find.text('Без даты не посчитать, сколько ждать ответа'),
      findsOneWidget,
    );
    expect(harness.router.situationCalls, 0);

    await tester.tap(find.text('Лично через канцелярию (под штамп)'));
    await tester.pumpAndSettle();

    expect(find.text('Выберите способ'), findsNothing);
  });

  testWidgets('«Да»: способ и дата — к ситуации без региона и долга', (
    tester,
  ) async {
    await pumpWith(
      tester,
      EnforcementStatus.notOpened,
      enforcement: EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
        writChannel: SubmissionChannel.post,
        writReceivedAt: DateTime(2026, 9, 14),
      ),
    );

    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    expect(find.byType(IntakeBlockError), findsNothing);
    verify(() => harness.mocks.saveStep(any())).called(1);
  });

  testWidgets(
    '«Нет»: «Найти ОСП», поле о должнике — в форму, без долга проходит, регион обязателен',
    (tester) async {
      when(harness.mocks.links.openOspSearch).thenAnswer((_) async {});
      await pumpWith(
        tester,
        EnforcementStatus.notOpened,
        enforcement: const EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
        ),
      );

      await tester.tap(find.text('Найти ОСП'));
      await tester.pump();
      verify(harness.mocks.links.openOspSearch).called(1);

      final known = find.byType(AppTextArea);
      await tester.ensureVisible(known);
      await tester.enterText(
        find.descendant(of: known, matching: find.byType(EditableText)),
        'Работает вахтой',
      );
      await tester.pump();

      expect(
        harness.session.formOf<EnforcementForm>()?.knownInfo,
        'Работает вахтой',
      );
      expect(find.text('15 / 500'), findsOneWidget);

      await tester.tap(find.text('К описанию ситуации'));
      await tester.pumpAndSettle();

      expect(
        find.widgetWithText(IntakeBlockError, 'Выберите регион'),
        findsOneWidget,
      );
      expect(find.text('Укажите сумму, можно примерную'), findsNothing);
      verifyNever(() => harness.mocks.saveStep(any()));
    },
  );

  testWidgets('«Нет»: поле о должнике — не больше 500 символов', (
    tester,
  ) async {
    await pumpWith(
      tester,
      EnforcementStatus.notOpened,
      enforcement: const EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: false,
      ),
    );

    final known = find.byType(AppTextArea);
    await tester.ensureVisible(known);
    await tester.enterText(
      find.descendant(of: known, matching: find.byType(EditableText)),
      'а' * 600,
    );
    await tester.pump();

    expect(
      harness.session.formOf<EnforcementForm>()?.knownInfo.length,
      EnforcementForm.knownInfoMaxLength,
    );
    expect(find.text('500 / 500'), findsOneWidget);
  });

  testWidgets('дата получения листа позже сегодня — ошибка у поля', (
    tester,
  ) async {
    await pumpWith(
      tester,
      EnforcementStatus.notOpened,
      enforcement: EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: true,
        writChannel: SubmissionChannel.post,
        writReceivedAt: harness.mocks.clock.now().add(const Duration(days: 3)),
      ),
    );

    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    expect(find.text('Дата не может быть позже сегодняшней'), findsOneWidget);
    expect(harness.router.situationCalls, 0);
  });

  testWidgets('«Окончено»: дата и вопросы окончания, шаг 5 из 5', (
    tester,
  ) async {
    await pumpWith(tester, EnforcementStatus.closed);

    expect(find.text('Анкета · шаг 5 из 5'), findsOneWidget);
    expect(find.text('Окончено'), findsOneWidget);
    expect(find.text('Номер ИП'), findsOneWidget);
    final question = find.text('По какому основанию окончено?');
    await tester.ensureVisible(question);
    expect(question, findsOneWidget);
    expect(find.text('Терялся ли исполнительный лист?'), findsOneWidget);
    expect(
      find.text('Есть ли на руках постановление об окончании?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Невозможность взыскания (нет имущества)'));
    await tester.pump();

    expect(
      harness.session.formOf<EnforcementForm>()?.closedReason,
      ClosedReason.impossible,
    );
  });

  testWidgets('короткая ветка: сохранённый S4.4 ведёт к ситуации', (
    tester,
  ) async {
    when(() => harness.mocks.saveStep(any()))
        .thenAnswer((_) async => const Result.success(null));
    await pumpWith(
      tester,
      EnforcementStatus.closed,
      enforcement: const EnforcementDraft(
        status: EnforcementStatus.closed,
        region: '77',
        debtAmount: 0,
      ),
    );

    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    expect(harness.router.situationCalls, 1);
    // Статус уходит в S5: чипсы по нему выбирает навигация (D73).
    expect(harness.router.situationStatuses, [EnforcementStatus.closed]);
  });

  Finder fieldOf(String label) => find.descendant(
    of: find.ancestor(
      of: find.text(label),
      matching: find.byType(AppTextField),
    ),
    matching: find.byType(EditableText),
  );

  testWidgets('ОСП вручную — в форму', (tester) async {
    await harness.pumpEnforcement(tester);

    await tester.enterText(fieldOf('Название отдела'), 'ОСП по ЦАО');
    await tester.enterText(fieldOf('Адрес отдела'), 'Москва, ул. Садовая, 3');

    final form = harness.session.formOf<EnforcementForm>();
    expect(form?.ospName, 'ОСП по ЦАО');
    expect(form?.ospAddress, 'Москва, ул. Садовая, 3');
  });

  testWidgets('ОСП из черновика — в полях', (tester) async {
    await pumpWith(
      tester,
      EnforcementStatus.active,
      enforcement: const EnforcementDraft(
        status: EnforcementStatus.active,
        ospName: 'ОСП по ЦАО',
        ospAddress: 'Москва',
      ),
    );

    expect(find.text('ОСП по ЦАО'), findsOneWidget);
    expect(find.text('Москва'), findsOneWidget);
  });

  testWidgets('«Не знаю» у начальника ОСП и тач-зона ссылки', (tester) async {
    await harness.pumpEnforcement(tester);
    await tester.ensureVisible(find.byType(UnknownAnswerField));
    // На шаге две ссылки: «Не знаю» и «Проверить в базе ФССП».
    final unknownLink = find.descendant(
      of: find.byType(UnknownAnswerField),
      matching: find.byType(TextLink),
    );

    final link = tester.getSize(unknownLink);
    expect(link.height, greaterThanOrEqualTo(AlgShapes.minTouch));
    expect(link.width, greaterThanOrEqualTo(AlgShapes.minTouch));

    await tester.tap(unknownLink);
    await tester.pump();

    expect(find.text('Ввести'), findsOneWidget);
    expect(
      harness.session.formOf<EnforcementForm>()?.isOspHeadNameUnknown,
      isTrue,
    );
  });

  testWidgets('сумма с копейками по «Дальше» — текст SPEC §5', (tester) async {
    await harness.pumpEnforcement(tester);
    final amount = find.descendant(
      of: find.byType(AmountField),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(amount);
    await tester.enterText(amount, '320 000,50');

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Только цифры, без копеек'), findsOneWidget);
  });

  testWidgets('чипы постановления и тач-зона 48', (tester) async {
    await harness.pumpEnforcement(tester);
    await tester.ensureVisible(find.text('Не знаю').last);

    for (final chip in <String>['Да', 'Нет', 'Не знаю']) {
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text(chip).last,
                matching: find.byType(FilterPill),
              ),
            )
            .height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    }

    await tester.tap(find.text('Нет').last);
    await tester.pump();

    expect(
      harness.session.formOf<EnforcementForm>()?.hasCalcOrder,
      YesNoUnknown.no,
    );
  });

  testWidgets('шаг с суммой и регионом проходит «Дальше»', (tester) async {
    await harness.pumpEnforcement(
      tester,
      draft: const IntakeDraft(
        enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
      ),
    );

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(harness.stepOf(tester), IntakeStep.debtor);
  });

  testWidgets('пустая сумма по «Дальше» — ошибка, шаг не меняется', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Укажите сумму, можно примерную'), findsOneWidget);
    expect(harness.stepOf(tester), IntakeStep.enforcement);
  });

  testWidgets('«Проверяли на сайте ФССП» — нет при «Не возбуждено»', (
    tester,
  ) async {
    await pumpWith(
      tester,
      EnforcementStatus.notOpened,
      enforcement: const EnforcementDraft(
        status: EnforcementStatus.notOpened,
        writSent: false,
      ),
    );

    expect(find.text('Проверяли на сайте ФССП?'), findsNothing);
    expect(find.text('Проверить в базе ФССП'), findsNothing);
  });

  testWidgets('«Проверить в базе ФССП» открывает базу, ответ не меняется', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);
    final link = find.widgetWithText(TextLink, 'Проверить в базе ФССП');
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();

    expect(
      tester.getSize(link).height,
      greaterThanOrEqualTo(AlgShapes.minTouch),
    );

    await tester.tap(link);
    await tester.pump();

    verify(harness.mocks.links.openFsspDatabase).called(1);
    verifyNever(harness.mocks.links.openWantedRegistry);
    expect(harness.session.formOf<EnforcementForm>()?.inFsspDatabase, isNull);
  });

  testWidgets('регион: выбор поверх анкеты, название и код, крестик', (
    tester,
  ) async {
    harness.router.nextRegion = '77';
    await harness.pumpEnforcement(tester);
    final field = find.text('Выберите регион');
    await tester.ensureVisible(field);

    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(harness.router.regionRequests, <String?>[null]);
    expect(find.text('Москва'), findsOneWidget);
    expect(find.text('77'), findsOneWidget);
    expect(harness.session.formOf<EnforcementForm>()?.region, '77');

    await tester.tap(find.bySemanticsLabel('Сбросить регион'));
    await tester.pumpAndSettle();

    expect(find.text('Выберите регион'), findsOneWidget);
    expect(harness.session.formOf<EnforcementForm>()?.region, isNull);
  });

  testWidgets('без региона по «Дальше» — ошибка у поля, шаг не меняется', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      draft: const IntakeDraft(
        enforcement: EnforcementDraft(debtAmount: 100000),
      ),
    );

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    // Подсказка пустого поля и ошибка под ним — один текст (черновик ⏳ Q55).
    expect(find.text('Выберите регион'), findsNWidgets(2));
    expect(find.byType(IntakeBlockError), findsOneWidget);
    expect(harness.stepOf(tester), IntakeStep.enforcement);
  });

  testWidgets('плашка ОСП: регион выбран — «Открыть сайт» его управления', (
    tester,
  ) async {
    await harness.pumpEnforcement(
      tester,
      draft: const IntakeDraft(enforcement: EnforcementDraft(region: '22')),
    );
    final open = find.text('Открыть сайт');
    await tester.ensureVisible(open);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Откройте сайт управления ФССП вашего региона'),
      findsOneWidget,
    );

    await tester.tap(open);
    await tester.pump();

    verify(
      () => harness.mocks.links.openRegionSite(Uri.https('r22.fssp.gov.ru')),
    ).called(1);
  });

  testWidgets('плашка ОСП без региона — инструкция без кнопки', (tester) async {
    await harness.pumpEnforcement(tester);

    expect(
      find.textContaining('Откройте сайт управления ФССП вашего региона'),
      findsOneWidget,
    );
    expect(find.text('Открыть сайт'), findsNothing);
  });

  testWidgets('регион: «назад» с выбора ничего не меняет', (tester) async {
    await harness.pumpEnforcement(
      tester,
      draft: const IntakeDraft(enforcement: EnforcementDraft(region: '50')),
    );
    final field = find.text('Московская область');
    await tester.ensureVisible(field);

    await tester.tap(field);
    await tester.pumpAndSettle();

    expect(harness.router.regionRequests, <String?>['50']);
    expect(find.text('Московская область'), findsOneWidget);
  });

  testWidgets('«По сегодня» выключает поле «По» с подсказкой «Сегодня»', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);
    final toggle = find.text('По сегодня');
    await tester.ensureVisible(toggle);

    await tester.tap(toggle);
    await tester.pump();

    expect(find.text('Сегодня'), findsOneWidget);
    expect(
      harness.session.formOf<EnforcementForm>()?.isDebtPeriodToToday,
      isTrue,
    );
    final to = tester.widget<DateField>(
      find.ancestor(of: find.text('Сегодня'), matching: find.byType(DateField)),
    );
    expect(to.enabled, isFalse);
  });

  testWidgets('постановление: «Да» — дата, «Не знаю» — «запрашивали»', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);
    await tester.ensureVisible(find.text('Не знаю').last);

    await tester.tap(find.text('Да').last);
    await tester.pumpAndSettle();
    expect(find.text('Дата постановления о расчёте'), findsOneWidget);
    expect(find.text('Запрашивали помесячный расчёт?'), findsNothing);

    await tester.tap(find.text('Не знаю').last);
    await tester.pumpAndSettle();
    expect(find.text('Дата постановления о расчёте'), findsNothing);
    expect(find.text('Запрашивали помесячный расчёт?'), findsOneWidget);
  });
}
