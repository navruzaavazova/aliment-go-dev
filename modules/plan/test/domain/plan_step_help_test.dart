import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:reference/reference.dart';

import '../support/plan_fixture.dart';

/// Тексты клиента по id в шаге (D82, SPEC AG-0047): инструкции, плашки
/// банка, ссылки с условием.
void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());

  PlanScreenData build({
    QuestionBank? bank,
    Facts facts = const Facts(),
    PlanVersionArchive? archive,
  }) => PlanGrouping.build(
    plan: PlanFixture.withStepHelp(),
    caseTitle: PlanFixture.caseTitle,
    facts: facts,
    catalog: PlanFixture.catalog,
    resolver: resolver,
    today: PlanFixture.today,
    bank: bank,
    archive: archive,
  );

  PlanStepItem stepAt(PlanScreenData data, int planNumber) =>
      data.allSteps.firstWhere((step) => step.planNumber == planNumber);

  test('инструкция без шагов — плашка, её сайт — к сайтам шага', () {
    final step = stepAt(build(bank: PlanFixture.helpBank), 1);

    expect(
      step.instruction,
      'Зайдите на сайт ТУ Росимущества  своего региона.',
    );
    expect(step.howTo, isNull);
    expect(step.links, [StepLink.torgiGovLots, StepLink.rosimRegional]);
    expect(step.linkRows, isFalse);
  });

  test('инструкция с шагами — кнопка и шит, цитата с ФИО и ОСП дела', () {
    const facts = Facts(
      debtor: Debtor(fullName: 'Козлов Дмитрий Сергеевич'),
      enforcement: Enforcement(osp: Osp(name: 'Ленинский РОСП')),
    );
    final step = stepAt(build(bank: PlanFixture.helpBank, facts: facts), 2);
    final howTo = step.howTo!;

    expect(step.instruction, isNull);
    // Сайт шита — кнопкой в шите, не к сайтам шага.
    expect(step.links, isEmpty);
    expect(howTo.title, 'Как подать обращение в ТУ Росимущества');
    expect(howTo.subtitle, 'В ТУ Росимущества вашего региона');
    expect(howTo.note, 'Ответ — на почту');
    expect(howTo.link, StepLink.rosimRegional);
    expect(howTo.steps.first.quote, isNull);
    expect(
      howTo.steps.last.quote?.copy,
      'Прошу сообщить (Козлов Дмитрий Сергеевич), (Ленинский РОСП)',
    );
    expect(howTo.steps.last.quote?.display, startsWith('«'));
  });

  test('ссылки с условием — строками; плашка банка вместо текста модели', () {
    final step = stepAt(build(bank: PlanFixture.helpBank), 3);

    expect(step.linkRows, isTrue);
    expect(step.notes, const [
      PlanStepNote(
        kind: PlanStepNoteKind.lawyer,
        title: 'Математика сложная?',
        text: 'Обратитесь к юристу.',
      ),
    ]);
  });

  test('плашки адм. иска: госпошлина — нейтральная, юрист — текст банка', () {
    final step = stepAt(build(bank: PlanFixture.helpBank), 4);

    expect(step.notes, const [
      PlanStepNote(
        kind: PlanStepNoteKind.stateFee,
        text: 'Госпошлина 3 000 рублей.',
      ),
      PlanStepNote(
        kind: PlanStepNoteKind.lawyer,
        text: 'Рекомендуем вести дело с юристом.',
      ),
    ]);
  });

  test('банк без инструкций и плашек (до v4) — слотов нет, как раньше', () {
    final data = build(bank: PlanFixture.blockBank);

    expect(stepAt(data, 1).instruction, isNull);
    expect(stepAt(data, 2).howTo, isNull);
    // Кода нет в банке, текст модели пустой — пустой плашки нет.
    expect(stepAt(data, 3).notes, isEmpty);
    expect(stepAt(data, 4).notes, const [
      PlanStepNote(kind: PlanStepNoteKind.other, text: 'текст модели'),
    ]);
  });

  test('банк не загрузился — плашки по кодам без текста модели пропущены', () {
    final data = build();

    expect(stepAt(data, 3).notes, isEmpty);
    expect(stepAt(data, 4).notes.map((note) => note.text), ['текст модели']);
  });

  test('банка нет — без справки', () {
    final data = build();

    expect(data.allSteps.map((step) => step.instruction), everyElement(isNull));
    expect(data.allSteps.map((step) => step.howTo), everyElement(isNull));
  });

  test('прежняя версия — справка на месте (SPEC AG-0047 §9)', () {
    final data = build(
      bank: PlanFixture.helpBank,
      archive: const PlanVersionArchive(version: 1),
    );

    expect(stepAt(data, 1).instruction, isNotNull);
    expect(stepAt(data, 2).howTo, isNotNull);
    expect(stepAt(data, 3).notes.single.kind, PlanStepNoteKind.lawyer);
  });

  test('сайт инструкции из банка с незнакомым id — пропущен', () {
    final bank = QuestionBank(
      version: 'v4',
      questions: const [],
      blocks: [
        QuestionBlock(
          id: 'arrest_sale',
          title: 'Арест',
          hint: '',
          order: 1,
          instructions: [
            BlockInstruction(
              id: 'lot_search',
              title: 'Лот',
              text: 'Текст',
              link: 'gosuslugi',
            ),
            BlockInstruction(
              id: 'rosim_request',
              title: 'Как подать',
              steps: const [BlockInstructionStep(text: 'Шаг')],
              link: 'gosuslugi',
            ),
          ],
        ),
      ],
    );
    final data = build(bank: bank);

    expect(stepAt(data, 1).links, [StepLink.torgiGovLots]);
    expect(stepAt(data, 2).howTo?.link, isNull);
  });
}
