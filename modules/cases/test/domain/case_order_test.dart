import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_order.dart';
import 'package:cases/domain/case_state_resolver.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  final today = DateTime(2026, 10, 20);

  CaseListItem item(CaseSummary value, {LocalIntakeDraft? draft}) =>
      CaseListItem(
        summary: value,
        state: CaseStateResolver.resolve(value, draft: draft, today: today),
      );

  List<String> ids(List<CaseListItem> items) => [
    for (final value in items) value.summary?.id ?? 'local',
  ];

  test('s2-sorted: срок вышел → отказ → нужны данные → ждём → черновик', () {
    final sorted = CaseOrder.sort([
      item(summary('draft', status: CaseStatus.draft)),
      item(
        summary(
          'wait',
          digest: digest(
            awaitingReply: 1,
            nearestReply: nearestReply(DateTime(2026, 10, 12)),
          ),
        ),
      ),
      item(summary('fields', kind: NextActionKind.missingData)),
      item(summary('refusal', action: appeal(dueAt: DateTime(2026, 10, 22)))),
      item(
        summary(
          'overdue',
          action: NextAction(
            kind: NextActionKind.responseOverdue,
            dueAt: DateTime(2026, 9, 30),
          ),
        ),
      ),
    ]);

    expect(ids(sorted), ['overdue', 'refusal', 'fields', 'wait', 'draft']);
  });

  test('идёт разбор — между «план устарел» и «ждём ответ»', () {
    final sorted = CaseOrder.sort([
      item(summary('wait', digest: digest(awaitingReply: 1))),
      item(summary('busy', activeTurnId: 'turn-2')),
      item(summary('stale', kind: NextActionKind.planStale)),
    ]);

    expect(ids(sorted), ['stale', 'busy', 'wait']);
  });

  test('срок вышел — ближайший срок раньше', () {
    NextAction overdue(int day) => NextAction(
      kind: NextActionKind.responseOverdue,
      dueAt: DateTime(2026, 10, day),
    );

    final sorted = CaseOrder.sort([
      item(summary('late', action: overdue(10))),
      item(summary('early', action: overdue(1))),
    ]);

    expect(ids(sorted), ['early', 'late']);
  });

  test('выход: со сроком по сроку, без срока и истёкший — по ответу ↓', () {
    final sorted = CaseOrder.sort([
      item(
        summary(
          'expired',
          action: appeal(
            dueAt: DateTime(2026, 10),
            responseAt: DateTime(2026, 9, 10),
          ),
        ),
      ),
      item(
        summary(
          'reply',
          action: appeal(
            reason: ExitReason.formalReply,
            responseAt: DateTime(2026, 10, 15),
          ),
        ),
      ),
      item(summary('later', action: appeal(dueAt: DateTime(2026, 10, 30)))),
      item(summary('sooner', action: appeal(dueAt: DateTime(2026, 10, 21)))),
      item(summary('undated', action: appeal())),
    ]);

    expect(ids(sorted), ['sooner', 'later', 'reply', 'expired', 'undated']);
  });

  test('ждём ответ — ближайший срок раньше, все в пути — после', () {
    final sorted = CaseOrder.sort([
      item(summary('transit', digest: digest(awaitingReply: 2))),
      item(
        summary(
          'late',
          digest: digest(
            awaitingReply: 1,
            nearestReply: nearestReply(DateTime(2026, 11, 2)),
          ),
        ),
      ),
      item(
        summary(
          'soon',
          digest: digest(
            awaitingReply: 1,
            nearestReply: nearestReply(DateTime(2026, 10, 25)),
          ),
        ),
      ),
    ]);

    expect(ids(sorted), ['soon', 'late', 'transit']);
  });

  test('3–6 и черновики — свежее раньше, при равенстве — по id', () {
    final sorted = CaseOrder.sort([
      item(
        summary(
          'b',
          kind: NextActionKind.missingData,
          updatedAt: DateTime.utc(2026, 10, 5),
        ),
      ),
      item(
        summary(
          'old',
          kind: NextActionKind.missingData,
          updatedAt: DateTime.utc(2026, 9),
        ),
      ),
      item(
        summary(
          'a',
          kind: NextActionKind.missingData,
          updatedAt: DateTime.utc(2026, 10, 5),
        ),
      ),
    ]);

    expect(ids(sorted), ['a', 'b', 'old']);
  });

  test('черновики в конце, анкета без дела — первой среди них', () {
    final sorted = CaseOrder.sort([
      item(summary('draft', status: CaseStatus.draft)),
      CaseListItem.localDraft(const LocalIntakeDraft(finished: false)),
      item(summary('nothing', kind: NextActionKind.unknown)),
      item(summary('stop', kind: NextActionKind.stop)),
    ]);

    expect(ids(sorted), ['stop', 'nothing', 'local', 'draft']);
  });
}
