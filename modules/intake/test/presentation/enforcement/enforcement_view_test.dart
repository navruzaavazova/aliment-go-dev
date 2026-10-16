import 'package:alimony_core/alimony_core.dart';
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

  Future<void> selectStatus(WidgetTester tester, String label) async {
    await tester.tap(find.text(label).first);
    await tester.pumpAndSettle();
  }

  testWidgets('первый вход: шаг 4 из 6, «Возбуждено», поля производства', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);

    expect(find.text('Анкета · шаг 4 из 6'), findsOneWidget);
    expect(
      tester
          .widget<SegmentedTabs>(find.byType(SegmentedTabs).first)
          .selectedIndex,
      0,
    );
    expect(find.text('Номер ИП'), findsOneWidget);
    expect(find.text('Пристав'), findsOneWidget);
    expect(find.text('Начальник ОСП'), findsOneWidget);
    expect(find.text('Название отдела'), findsOneWidget);
    expect(find.text('Адрес отдела'), findsOneWidget);
  });

  testWidgets('«Не возбуждено» оставляет ОСП и долг', (tester) async {
    await harness.pumpEnforcement(tester);

    await selectStatus(tester, 'Не возбуждено');

    expect(find.text('Номер ИП'), findsNothing);
    expect(find.text('Пристав'), findsNothing);
    expect(find.text('Начальник ОСП'), findsNothing);
    expect(find.text('Название отдела'), findsOneWidget);
    expect(find.text('Адрес отдела'), findsOneWidget);
    expect(find.text('Сумма, ₽'), findsOneWidget);
  });

  testWidgets('«Окончено» добавляет дату окончания', (tester) async {
    await harness.pumpEnforcement(tester);
    expect(find.text('Окончено'), findsOneWidget);

    await selectStatus(tester, 'Окончено');

    // Вкладка и подпись поля даты окончания.
    expect(find.text('Окончено'), findsNWidgets(2));
  });

  Finder fieldOf(String label) => find.descendant(
    of: find.ancestor(
      of: find.text(label),
      matching: find.byType(AppTextField),
    ),
    matching: find.byType(EditableText),
  );

  testWidgets('ОСП вручную — в форму, переживает смену статуса', (
    tester,
  ) async {
    await harness.pumpEnforcement(tester);

    await tester.enterText(fieldOf('Название отдела'), 'ОСП по ЦАО');
    await tester.enterText(fieldOf('Адрес отдела'), 'Москва, ул. Садовая, 3');
    await selectStatus(tester, 'Не возбуждено');
    await selectStatus(tester, 'Окончено');

    final form = harness.session.formOf<EnforcementForm>();
    expect(form?.ospName, 'ОСП по ЦАО');
    expect(form?.ospAddress, 'Москва, ул. Садовая, 3');
    expect(find.text('ОСП по ЦАО'), findsOneWidget);
  });

  testWidgets('ОСП из черновика — в полях', (tester) async {
    await harness.pumpEnforcement(
      tester,
      draft: const IntakeDraft(
        enforcement: EnforcementDraft(
          status: EnforcementStatus.active,
          ospName: 'ОСП по ЦАО',
          ospAddress: 'Москва',
        ),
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
    await harness.pumpEnforcement(tester);
    expect(find.text('Проверяли на сайте ФССП?'), findsOneWidget);
    expect(find.text('Проверить в базе ФССП'), findsOneWidget);

    await selectStatus(tester, 'Не возбуждено');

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
