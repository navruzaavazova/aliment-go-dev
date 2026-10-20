import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_pill.dart';
import 'package:cases/domain/entities/case_pill_kind.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  CasePillKind? pillOf(CaseSummary value, {bool draft = false}) =>
      CasePill.of(value, hasUnfinishedDraft: draft);

  test('идёт разбор — важнее всего', () {
    expect(
      pillOf(
        summary('a', kind: NextActionKind.missingData, activeTurnId: 't'),
        draft: true,
      ),
      CasePillKind.processing,
    );
  });

  test('серверный повод — своя пилюля', () {
    const expected = {
      NextActionKind.responseOverdue: CasePillKind.responseOverdue,
      NextActionKind.appealRunning: CasePillKind.appealRunning,
      NextActionKind.stop: CasePillKind.stop,
      NextActionKind.missingData: CasePillKind.missingData,
      NextActionKind.readyToSubmit: CasePillKind.readyToSubmit,
      NextActionKind.planStale: CasePillKind.planStale,
    };

    for (final MapEntry(:key, :value) in expected.entries) {
      expect(pillOf(summary('a', kind: key)), value, reason: '$key');
    }
  });

  test('черновик — по статусу дела и по анкете на устройстве', () {
    expect(pillOf(summary('a', status: CaseStatus.draft)), CasePillKind.draft);
    expect(pillOf(summary('a'), draft: true), CasePillKind.draft);
  });

  test('план устарел без повода — «План устарел»', () {
    expect(
      pillOf(summary('a', planStatus: PlanStatus.stale)),
      CasePillKind.planStale,
    );
  });

  test('ждём ответа и незнакомый kind — без пилюли', () {
    expect(pillOf(summary('a')), isNull);
    expect(pillOf(summary('a', kind: NextActionKind.unknown)), isNull);
  });
}
