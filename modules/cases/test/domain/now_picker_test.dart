import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_order.dart';
import 'package:cases/domain/case_state_resolver.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/domain/now_picker.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  final today = DateTime(2026, 10, 20);

  List<CaseListItem> sorted(List<CaseSummary> cases) => CaseOrder.sort([
    for (final value in cases)
      CaseListItem(
        summary: value,
        state: CaseStateResolver.resolve(value, draft: null, today: today),
      ),
  ]);

  test('дел нет — карточки нет', () {
    final selection = NowPicker.pick(const []);

    expect(selection.top, isNull);
    expect(selection.moreCount, 0);
  });

  test('уровни 1–6 в порядке списка, первое — «Сейчас» (П-1)', () {
    final selection = NowPicker.pick(
      sorted([
        summary('stale', kind: NextActionKind.planStale),
        summary('ready', kind: NextActionKind.readyToSubmit),
        summary('missing', kind: NextActionKind.missingData),
        summary('stop', kind: NextActionKind.stop),
        summary('appeal', kind: NextActionKind.appealRunning),
        summary('overdue', kind: NextActionKind.responseOverdue),
      ]),
    );

    expect(selection.all.map((item) => item.kind), [
      CaseStateKind.overdue,
      CaseStateKind.appeal,
      CaseStateKind.stop,
      CaseStateKind.needsFields,
      CaseStateKind.ready,
      CaseStateKind.planStale,
    ]);
    expect(selection.top?.caseId, 'overdue');
    expect(selection.moreCount, 5);
  });

  test('«Ещё N» без идущего разбора, ожидания и черновиков', () {
    final selection = NowPicker.pick([
      ...sorted([
        summary('missing', kind: NextActionKind.missingData),
        summary('busy', activeTurnId: 'turn-2'),
        summary('wait', digest: digest(awaitingReply: 1)),
        summary('draft', status: CaseStatus.draft),
      ]),
      CaseListItem.localDraft(const LocalIntakeDraft(finished: false)),
    ]);

    expect(selection.all.map((item) => item.caseId), ['missing']);
    expect(selection.moreCount, 0);
  });

  test('идёт разбор и план устарел — дела в «Сейчас» нет', () {
    final selection = NowPicker.pick(
      sorted([
        summary('a', kind: NextActionKind.planStale, activeTurnId: 'turn-2'),
      ]),
    );

    expect(selection.top, isNull);
  });
}
