import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/entities/now_kind.dart';
import 'package:cases/domain/now_picker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  NowSelection pick(
    List<CaseSummary> cases, {
    LocalIntakeDraft? draft,
    Map<String, DateTime> lastOpened = const {},
  }) => NowPicker.pick(cases: cases, draft: draft, lastOpened: lastOpened);

  List<(NowKind, String?)> order(NowSelection selection) => [
    for (final item in selection.all) (item.kind, item.caseId),
  ];

  const unfinished = LocalIntakeDraft(finished: false);
  const unfinishedA = LocalIntakeDraft(finished: false, caseId: 'a');

  test('дел и черновика нет — карточки нет', () {
    final selection = pick(const []);

    expect(selection.top, isNull);
    expect(selection.moreCount, 0);
  });

  test('шесть серверных уровней — по убыванию срочности SPEC §3', () {
    final selection = pick([
      summary('stale', kind: NextActionKind.planStale),
      summary('ready', kind: NextActionKind.readyToSubmit),
      summary('missing', kind: NextActionKind.missingData),
      summary('stop', kind: NextActionKind.stop),
      summary('appeal', kind: NextActionKind.appealRunning),
      summary('overdue', kind: NextActionKind.responseOverdue),
    ]);

    expect(order(selection), [
      (NowKind.responseOverdue, 'overdue'),
      (NowKind.appealRunning, 'appeal'),
      (NowKind.stop, 'stop'),
      (NowKind.missingData, 'missing'),
      (NowKind.readyToSubmit, 'ready'),
      (NowKind.planStale, 'stale'),
    ]);
    expect(selection.top?.caseTitle, 'Дело overdue');
    expect(selection.moreCount, 5);
  });

  test('ожидание ответа (next_action null) и незнакомый kind — повода нет', () {
    final selection = pick([
      summary('waiting'),
      summary('future', kind: NextActionKind.unknown),
    ]);

    expect(selection.all, isEmpty);
  });

  test('идёт разбор — повода нет, даже с next_action', () {
    final selection = pick([
      summary('busy', kind: NextActionKind.missingData, activeTurnId: 't'),
    ]);

    expect(selection.all, isEmpty);
  });

  group('равный уровень', () {
    final older = DateTime.utc(2026, 9, 28);
    final newer = DateTime.utc(2026, 10, 5);
    final cases = [
      summary('a', kind: NextActionKind.missingData, updatedAt: newer),
      summary('b', kind: NextActionKind.missingData, updatedAt: older),
    ];

    test('последнее открытое на устройстве — первым', () {
      final opened = {'a': older, 'b': newer};

      expect(pick(cases, lastOpened: opened).top?.caseId, 'b');
    });

    test('с отметкой — раньше, чем без неё', () {
      expect(pick(cases, lastOpened: {'b': older}).top?.caseId, 'b');
    });

    test('без отметок — свежее по updated_at', () {
      expect(pick(cases).top?.caseId, 'a');
    });

    test('отметка удалённого дела ни на что не влияет', () {
      final opened = {'gone': DateTime.utc(2026, 10, 20)};

      expect(order(pick(cases, lastOpened: opened)), [
        (NowKind.missingData, 'a'),
        (NowKind.missingData, 'b'),
      ]);
    });
  });

  group('анкета на устройстве (D45)', () {
    test('не закончена, дела нет — «Закончите анкету» без дела', () {
      final selection = pick(const [], draft: unfinished);

      expect(selection.top, const NowItem(kind: NowKind.intakeUnfinished));
    });

    test('закончена — повода нет', () {
      const finished = LocalIntakeDraft(finished: true, caseId: 'a');

      expect(pick([summary('a')], draft: finished).all, isEmpty);
    });

    test('уровень «нужны данные»: срочнее готового, после stop', () {
      final cases = [
        summary('ready', kind: NextActionKind.readyToSubmit),
        summary('stop', kind: NextActionKind.stop),
      ];

      expect(order(pick(cases, draft: unfinished)), [
        (NowKind.stop, 'stop'),
        (NowKind.intakeUnfinished, null),
        (NowKind.readyToSubmit, 'ready'),
      ]);
    });

    test('склейка с делом по case_id — один повод, старший', () {
      final cases = [summary('a', kind: NextActionKind.planStale)];
      final selection = pick(cases, draft: unfinishedA);

      expect(order(selection), [(NowKind.intakeUnfinished, 'a')]);
      expect(selection.top?.caseTitle, 'Дело a');
    });

    test('склейка: серверный повод старше анкеты — он', () {
      final cases = [summary('a', kind: NextActionKind.responseOverdue)];

      expect(order(pick(cases, draft: unfinishedA)), [
        (NowKind.responseOverdue, 'a'),
      ]);
    });

    test('дела черновика нет в списке — повод без дела, без дубля', () {
      final cases = [summary('b', kind: NextActionKind.missingData)];

      expect(order(pick(cases, draft: unfinishedA)), [
        (NowKind.missingData, 'b'),
        (NowKind.intakeUnfinished, null),
      ]);
    });
  });
}
