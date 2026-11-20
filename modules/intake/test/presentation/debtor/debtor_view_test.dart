import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  const wanted = 'Должник в официальном розыске?';
  const hiding = 'Есть ли признаки, что скрывается?';
  const employment = 'Что из себя представляет должник?';
  const marriage = 'Должник в новом браке?';
  const spouseProperty = 'Есть ли имущество на супругу?';
  const spouseKinds = 'Какое?';
  const administrative =
      'Привлекался ли к административной ответственности? (ст. 5.35.1 КоАП)';
  const administrativeDate = 'Дата постановления';
  const works = 'Отработал ли обязательные работы?';
  const criminal =
      'Привлекался ли к уголовной ответственности? (ст. 157 УК РФ)';

  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  /// Чип [label] в вопросе [question]: «Да · Нет · Не знаю» на шаге
  /// повторяются, вопрос — обычный или зависимый.
  Finder chipOf(String question, String label) => find.descendant(
    of: find.ancestor(
      of: find.text(question),
      matching: find.byWidgetPredicate(
        (widget) => widget is IntakeQuestion || widget is FollowUpBlock,
      ),
    ),
    matching: find.widgetWithText(FilterPill, label),
  );

  bool isSelected(WidgetTester tester, String question, String label) =>
      tester.widget<FilterPill>(chipOf(question, label)).selected;

  Future<void> tapChip(
    WidgetTester tester,
    String question,
    String label,
  ) async {
    final chip = chipOf(question, label);
    await tester.ensureVisible(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  Finder row(String title) => find.widgetWithText(ChecklistRow, title);

  bool isChecked(WidgetTester tester, String title) =>
      tester.widget<ChecklistRow>(row(title)).checked;

  Future<void> tapRow(WidgetTester tester, String title) async {
    final item = row(title);
    await tester.ensureVisible(item);
    await tester.pump();
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  Finder dateField() => find.descendant(
    of: find.widgetWithText(FollowUpBlock, administrativeDate),
    matching: find.byType(EditableText),
  );

  DebtorDraft? answers() => harness.session.formOf<DebtorForm>()?.answers;

  testWidgets('первый вход: шаг 6 из 7, группы, зависимых вопросов нет', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);

    expect(find.text('Анкета · шаг 6 из 7'), findsOneWidget);
    expect(find.text('О должнике'), findsOneWidget);
    expect(
      tester.widget<StepProgress>(find.byType(StepProgress)).value,
      IntakeRoute.full.progress(IntakeStep.debtor),
    );
    expect(
      find.text(
        'Всё необязательно. Что не знаете — пропустите, уточним позже.',
      ),
      findsOneWidget,
    );
    expect(find.text('РОЗЫСК'), findsOneWidget);
    expect(find.text(wanted), findsOneWidget);
    expect(find.text('Проверить в реестре розыска'), findsOneWidget);
    expect(find.text('Дальше'), findsOneWidget);
    expect(find.byType(FollowUpBlock), findsNothing);
    expect(
      tester
          .widgetList<FilterPill>(find.byType(FilterPill))
          .where((chip) => chip.selected),
      isEmpty,
    );
  });

  testWidgets('весь шаг: группы и вопросы клиента по порядку', (tester) async {
    await harness.pumpDebtor(tester, surfaceSize: const Size(402, 2600));

    for (final caps in <String>[
      'РОЗЫСК',
      'РАБОТА И ИМУЩЕСТВО',
      'СЕМЬЯ И ТРАНСПОРТ',
      'ОТВЕТСТВЕННОСТЬ',
      'ДОКУМЕНТЫ',
    ]) {
      expect(find.text(caps), findsOneWidget);
    }
    final questions = <String>[
      wanted,
      employment,
      'Есть ли имущество?',
      marriage,
      'Управляет ли ТС? (водительские права)',
      administrative,
      'Какие документы из материалов ИП есть на руках?',
    ];
    final tops = questions
        .map((question) => tester.getTopLeft(find.text(question)).dy)
        .toList();
    expect(tops, [...tops]..sort());
  });

  testWidgets('занятость: семь вариантов клиента, одиночный выбор', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);

    for (final label in <String>[
      'Работает официально',
      'Работает неофициально',
      'Пенсионер',
      'Работает официально и получает пенсию',
      'Не работает',
      'Скрывает доход',
      'Не знаю',
    ]) {
      expect(chipOf(employment, label), findsOneWidget);
    }

    await tapChip(tester, employment, 'Пенсионер');
    await tapChip(tester, employment, 'Работает официально и получает пенсию');

    expect(isSelected(tester, employment, 'Пенсионер'), isFalse);
    expect(answers()?.employment, Employment.officialAndPension);
  });

  testWidgets('повторное нажатие на выбранный чип снимает ответ', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);

    await tapChip(tester, employment, 'Не знаю');
    expect(answers()?.employment, Employment.unknown);
    expect(isSelected(tester, employment, 'Не знаю'), isTrue);

    await tapChip(tester, employment, 'Не знаю');

    expect(answers()?.employment, isNull);
    expect(isSelected(tester, employment, 'Не знаю'), isFalse);
  });

  testWidgets('розыск «Нет» и «Не знаю» открывают признаки, «Да» — нет', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);

    await tapChip(tester, wanted, 'Нет');
    expect(find.text(hiding), findsOneWidget);
    for (final label in <String>[
      'Пристав не может найти',
      'Сам скрывается',
      'Нет',
      'Не знаю',
    ]) {
      expect(chipOf(hiding, label), findsOneWidget);
    }

    await tapChip(tester, hiding, 'Сам скрывается');
    await tapChip(tester, wanted, 'Не знаю');
    expect(isSelected(tester, hiding, 'Сам скрывается'), isTrue);

    await tapChip(tester, wanted, 'Да');
    expect(find.text(hiding), findsNothing);
    expect(answers()?.hidingSigns, isNull);

    await tapChip(tester, wanted, 'Нет');
    expect(isSelected(tester, hiding, 'Сам скрывается'), isFalse);
  });

  testWidgets('снятый ответ о розыске закрывает признаки сокрытия', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);
    await tapChip(tester, wanted, 'Нет');

    await tapChip(tester, wanted, 'Нет');

    expect(find.text(hiding), findsNothing);
    expect(answers()?.wanted, isNull);
  });

  testWidgets('брак «Да» → имущество супруги «Да» → виды', (tester) async {
    await harness.pumpDebtor(tester);
    expect(find.text(spouseProperty), findsNothing);

    await tapChip(tester, marriage, 'Да');
    expect(find.text(spouseProperty), findsOneWidget);
    expect(find.text(spouseKinds), findsNothing);

    await tapChip(tester, spouseProperty, 'Да');
    expect(find.text(spouseKinds), findsOneWidget);
    for (final kind in <String>[
      'Автомобиль',
      'Квартира',
      'Дом',
      'Земельный участок',
      'Дачный дом',
    ]) {
      expect(row(kind), findsOneWidget);
    }

    await tapRow(tester, 'Квартира');
    await tapRow(tester, 'Автомобиль');

    expect(isChecked(tester, 'Квартира'), isTrue);
    expect(answers()?.spousePropertyKinds, [
      SpousePropertyKind.car,
      SpousePropertyKind.apartment,
    ]);
  });

  testWidgets('брак «Нет» скрывает ветку, снова «Да» — она пустая', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);
    await tapChip(tester, marriage, 'Да');
    await tapChip(tester, spouseProperty, 'Да');
    await tapRow(tester, 'Дом');

    await tapChip(tester, marriage, 'Нет');

    expect(find.text(spouseProperty), findsNothing);
    expect(find.text(spouseKinds), findsNothing);
    expect(answers()?.spouseProperty, isNull);
    expect(answers()?.spousePropertyKinds, isNull);

    await tapChip(tester, marriage, 'Да');
    expect(isSelected(tester, spouseProperty, 'Да'), isFalse);
    expect(find.text(spouseKinds), findsNothing);
  });

  testWidgets('имущество супруги «Нет» скрывает только виды', (tester) async {
    await harness.pumpDebtor(tester);
    await tapChip(tester, marriage, 'Да');
    await tapChip(tester, spouseProperty, 'Да');
    await tapRow(tester, 'Дом');

    await tapChip(tester, spouseProperty, 'Нет');

    expect(find.text(spouseProperty), findsOneWidget);
    expect(find.text(spouseKinds), findsNothing);
    expect(answers()?.spousePropertyKinds, isNull);
  });

  testWidgets('5.35.1 «Да» открывает дату, работы и 157 УК', (tester) async {
    await harness.pumpDebtor(tester);
    expect(find.text(criminal), findsNothing);

    await tapChip(tester, administrative, 'Да');

    expect(find.text(administrativeDate), findsOneWidget);
    expect(find.text(works), findsOneWidget);
    expect(find.text(criminal), findsOneWidget);
    // К-36 б (D84): без «Частично» и «Не назначали».
    for (final label in <String>['Отработал', 'Не отработал', 'Не знаю']) {
      expect(chipOf(works, label), findsOneWidget);
    }
    for (final label in <String>['Частично', 'Не назначали']) {
      expect(chipOf(works, label), findsNothing);
    }
  });

  testWidgets('5.35.1 «Нет» скрывает ветку, снова «Да» — она пустая', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);
    await tapChip(tester, administrative, 'Да');
    await tester.ensureVisible(dateField());
    await tester.enterText(dateField(), '20.02.2024');
    await tapChip(tester, works, 'Не отработал');
    await tapChip(tester, criminal, 'Да');

    await tapChip(tester, administrative, 'Нет');

    expect(find.text(administrativeDate), findsNothing);
    expect(find.text(works), findsNothing);
    expect(find.text(criminal), findsNothing);
    final form = harness.session.formOf<DebtorForm>();
    expect(form?.administrativeDate, isEmpty);
    expect(form?.answers.worksServed, isNull);
    expect(form?.answers.criminalStatus, isNull);

    await tapChip(tester, administrative, 'Да');

    expect(find.text('20.02.2024'), findsNothing);
    expect(isSelected(tester, works, 'Не отработал'), isFalse);
    expect(isSelected(tester, criminal, 'Да'), isFalse);
  });

  testWidgets('документы и «Ничего нет» исключают друг друга', (tester) async {
    await harness.pumpDebtor(tester);

    await tapRow(tester, 'Расчёт задолженности');
    await tapRow(tester, 'Другое');
    expect(answers()?.documentsOnHand, [
      DocumentOnHand.debtCalc,
      DocumentOnHand.other,
    ]);

    await tapRow(tester, 'Ничего нет');
    expect(isChecked(tester, 'Ничего нет'), isTrue);
    expect(isChecked(tester, 'Расчёт задолженности'), isFalse);
    expect(isChecked(tester, 'Другое'), isFalse);
    expect(answers()?.documentsOnHand, isEmpty);

    await tapRow(tester, 'Постановления об отказе');
    expect(isChecked(tester, 'Ничего нет'), isFalse);
    expect(answers()?.documentsOnHand, [DocumentOnHand.refusals]);
  });

  testWidgets('снятое «Ничего нет» — ответа снова нет', (tester) async {
    await harness.pumpDebtor(tester);

    await tapRow(tester, 'Ничего нет');
    await tapRow(tester, 'Ничего нет');

    expect(isChecked(tester, 'Ничего нет'), isFalse);
    expect(answers()?.documentsOnHand, isNull);
  });

  testWidgets('пустой шаг проходит «Дальше» — дальше S4.5', (tester) async {
    await harness.pumpDebtor(tester);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(harness.stepOf(tester), IntakeStep.submissions);
    final params =
        verify(() => harness.mocks.saveStep(captureAny())).captured.single
            as SaveIntakeStepParams;
    expect(params.step, IntakeStep.debtor);
    expect(params.draft.debtor, const DebtorDraft());
  });

  testWidgets('дата в будущем: ошибка у поля, шаг не меняется', (tester) async {
    await harness.pumpDebtor(tester);
    await tapChip(tester, administrative, 'Да');
    await tester.ensureVisible(dateField());
    await tester.enterText(dateField(), '21.09.2026');

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Дата не может быть позже сегодняшней'), findsOneWidget);
    expect(harness.stepOf(tester), IntakeStep.debtor);
    verifyNever(() => harness.mocks.saveStep(any()));
    // Экран прокручен к полю с ошибкой.
    expect(
      tester.getRect(dateField()).top,
      lessThan(tester.getRect(find.byType(StickyActionBar)).top),
    );

    await tester.enterText(dateField(), '20.09.2026');
    await tester.pump();
    expect(find.text('Дата не может быть позже сегодняшней'), findsNothing);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();
    expect(harness.stepOf(tester), IntakeStep.submissions);
  });

  testWidgets('несуществующая дата — «такой нет»', (tester) async {
    await harness.pumpDebtor(tester);
    await tapChip(tester, administrative, 'Да');
    await tester.ensureVisible(dateField());
    await tester.enterText(dateField(), '31.02.2024');

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Проверьте дату: такой нет'), findsOneWidget);
    expect(harness.stepOf(tester), IntakeStep.debtor);
  });

  testWidgets('«Проверить в реестре розыска» открывает реестр, ответ тот же', (
    tester,
  ) async {
    await harness.pumpDebtor(tester);
    final link = find.widgetWithText(TextLink, 'Проверить в реестре розыска');

    expect(
      tester.getSize(link).height,
      greaterThanOrEqualTo(AlgShapes.minTouch),
    );

    await tester.tap(link);
    await tester.pump();

    verify(harness.mocks.links.openWantedRegistry).called(1);
    verifyNever(harness.mocks.links.openFsspDatabase);
    expect(answers(), isNull);
  });

  testWidgets('чипы шага — тач-зона 48', (tester) async {
    await harness.pumpDebtor(tester);

    for (final chip in tester.widgetList<FilterPill>(find.byType(FilterPill))) {
      expect(chip.variant, ChipVariant.form);
    }
    expect(
      tester.getSize(chipOf(wanted, 'Не знаю')).height,
      greaterThanOrEqualTo(AlgShapes.minTouch),
    );
  });

  testWidgets('ответы из черновика — на экране, ветки раскрыты', (
    tester,
  ) async {
    await harness.pumpDebtor(
      tester,
      surfaceSize: const Size(402, 2600),
      draft: IntakeDraft(
        debtor: DebtorDraft(
          wanted: YesNoUnknown.unknown,
          hidingSigns: HidingSigns.bailiffSaysMissing,
          employment: Employment.hiddenIncome,
          newMarriage: YesNoUnknown.yes,
          spouseProperty: YesNoUnknown.yes,
          spousePropertyKinds: const [SpousePropertyKind.land],
          administrativeStatus: YesNoUnknown.yes,
          administrativeDate: DateTime(2024, 2, 20),
          worksServed: WorksServed.no,
          criminalStatus: YesNoUnknown.no,
          documentsOnHand: const [],
        ),
      ),
    );

    expect(isSelected(tester, wanted, 'Не знаю'), isTrue);
    expect(isSelected(tester, hiding, 'Пристав не может найти'), isTrue);
    expect(isSelected(tester, employment, 'Скрывает доход'), isTrue);
    expect(isChecked(tester, 'Земельный участок'), isTrue);
    expect(find.text('20.02.2024'), findsOneWidget);
    expect(isSelected(tester, works, 'Не отработал'), isTrue);
    expect(isSelected(tester, criminal, 'Нет'), isTrue);
    expect(isChecked(tester, 'Ничего нет'), isTrue);
  });

  testWidgets('крупный шрифт на 360: без переполнения', (tester) async {
    await harness.pumpDebtor(
      tester,
      textScale: 1.6,
      surfaceSize: const Size(360, 780),
      draft: const IntakeDraft(
        debtor: DebtorDraft(
          wanted: YesNoUnknown.no,
          newMarriage: YesNoUnknown.yes,
          spouseProperty: YesNoUnknown.yes,
          administrativeStatus: YesNoUnknown.yes,
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
