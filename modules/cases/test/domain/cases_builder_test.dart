import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  CasesOverview build(
    List<CaseSummary> cases, {
    LocalIntakeDraft? draft,
    Set<String> transferred = const {},
    bool isGuest = false,
  }) => CasesBuilder.build(
    cases: cases,
    draft: draft,
    transferred: transferred,
    today: DateTime(2026, 10, 20),
    isGuest: isGuest,
  );

  test('пусто — без карточек и «Сейчас»', () {
    final overview = build(const []);

    expect(overview.isEmpty, isTrue);
    expect(overview.now.top, isNull);
  });

  test('список отсортирован, «Сейчас» — первое дело с поводом', () {
    final overview = build([
      summary('wait', digest: digest(awaitingReply: 1)),
      summary('a', kind: NextActionKind.missingData),
    ]);

    expect(overview.cases.map((item) => item.summary?.id), ['a', 'wait']);
    expect(overview.cases.first.state.kind, CaseStateKind.needsFields);
    expect(overview.now.top?.caseId, 'a');
  });

  test('гость с анкетой — карточка-черновик с шагом, «Сейчас» нет', () {
    const draft = LocalIntakeDraft(finished: false, step: 3);
    final overview = build(const [], draft: draft, isGuest: true);

    expect(overview.cases.single.isLocalDraft, isTrue);
    expect(overview.cases.single.state.draftVariant, DraftVariant.step);
    expect(
      overview.cases.single.state.draftStep,
      const IntakeProgress(step: 3, total: 7),
    );
    expect(overview.now.top, isNull);
    expect(overview.isGuest, isTrue);
  });

  test('законченная анкета без дела — черновик «плана нет»', () {
    const draft = LocalIntakeDraft(finished: true);
    final overview = build(const [], draft: draft);

    expect(overview.cases.single.state.draftVariant, DraftVariant.noPlan);
    expect(overview.now.top, isNull);
  });

  test('анкета созданного дела — без дубля, черновик с шагом у дела', () {
    const draft = LocalIntakeDraft(finished: false, step: 2, caseId: 'a');
    final cases = [
      summary('a', status: CaseStatus.draft, planStatus: PlanStatus.none),
    ];
    final overview = build(cases, draft: draft);

    expect(overview.cases, hasLength(1));
    expect(overview.cases.single.state.draftVariant, DraftVariant.step);
  });

  test('законченная анкета, её дело в списке — без дубля', () {
    const draft = LocalIntakeDraft(finished: true, caseId: 'a');
    final overview = build([summary('a')], draft: draft);

    expect(overview.cases, hasLength(1));
  });

  test('законченная анкета, дела нет на сервере — призрака нет', () {
    const draft = LocalIntakeDraft(finished: true, caseId: 'gone');
    final overview = build([summary('b')], draft: draft);

    expect(overview.cases.map((item) => item.summary?.id), ['b']);
  });

  test('незаконченная анкета, дела нет на сервере — карточка в конце', () {
    const draft = LocalIntakeDraft(finished: false, caseId: 'gone');
    final overview = build([summary('b')], draft: draft);

    expect(overview.cases, hasLength(2));
    expect(overview.cases.last.isLocalDraft, isTrue);
  });

  test('перенесённое из гостя — пометка только у своего дела', () {
    final overview = build(
      [summary('a'), summary('b')],
      transferred: {'b', 'gone'},
    );

    expect(
      {for (final item in overview.cases) item.summary?.id: item.isTransferred},
      {'a': false, 'b': true},
    );
  });

  group('завершённые (AG-0031)', () {
    CaseSummary archived(String id, DateTime at) => summary(
      id,
      status: CaseStatus.archived,
      archivedAt: at,
      kind: NextActionKind.responseOverdue,
    );

    test('отдельно, новые сверху; вне «Сейчас» и списка в работе', () {
      final overview = build([
        summary('a', kind: NextActionKind.missingData),
        archived('old', DateTime(2026, 9)),
        archived('new', DateTime(2026, 10)),
      ]);

      expect(overview.cases.map((item) => item.summary?.id), ['a']);
      expect(overview.archived.map((item) => item.id), ['new', 'old']);
      expect(overview.now.top?.summary.id, 'a');
      expect(overview.isOnlyArchived, isFalse);
    });

    test('только завершённые — не пусто, а Д-105', () {
      final overview = build([archived('x', DateTime(2026, 10))]);

      expect(overview.isEmpty, isFalse);
      expect(overview.isOnlyArchived, isTrue);
      expect(overview.now.top, isNull);
    });
  });

  group('without — ждут удаления (AG-0031)', () {
    test('дело скрыто, «Сейчас» пересчитан, порядок сохранён', () {
      final overview = build([
        summary('a', kind: NextActionKind.responseOverdue),
        summary('b', kind: NextActionKind.missingData),
        summary('c'),
      ]);

      final shown = overview.without(caseIds: {'a'});

      expect(shown.cases.map((item) => item.summary?.id), ['b', 'c']);
      expect(shown.now.top?.summary.id, 'b');
    });

    test('анкета без дела скрыта; завершённое — тоже по id', () {
      final archivedCase = summary(
        'x',
        status: CaseStatus.archived,
        archivedAt: DateTime(2026, 10),
      );
      const draft = LocalIntakeDraft(finished: false, step: 3);
      final overview = build([archivedCase], draft: draft);

      final shown = overview.without(caseIds: {'x'}, localDraft: true);

      expect(shown.isEmpty, isTrue);
    });

    test('скрывать нечего — тот же объект', () {
      final overview = build([summary('a')]);

      expect(identical(overview.without(), overview), isTrue);
    });
  });
}
