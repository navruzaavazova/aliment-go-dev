import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/case_pill_kind.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  CasesOverview build(
    List<CaseSummary> cases, {
    LocalIntakeDraft? draft,
    bool isGuest = false,
  }) => CasesBuilder.build(
    cases: cases,
    draft: draft,
    lastOpened: const {},
    isGuest: isGuest,
  );

  test('пусто — без карточек и «Сейчас»', () {
    final overview = build(const []);

    expect(overview.isEmpty, isTrue);
    expect(overview.now.top, isNull);
  });

  test('порядок сервера сохраняется, пилюли по делам', () {
    final overview = build([
      summary('a', kind: NextActionKind.missingData),
      summary('b'),
    ]);

    expect(overview.cases, [
      CaseListItem(
        summary: summary('a', kind: NextActionKind.missingData),
        pill: CasePillKind.missingData,
      ),
      CaseListItem(summary: summary('b')),
    ]);
  });

  test('гость с анкетой — одна карточка-черновик и «Закончите анкету»', () {
    const draft = LocalIntakeDraft(finished: false);
    final overview = build(const [], draft: draft, isGuest: true);

    expect(overview.cases, [const CaseListItem.localDraft()]);
    expect(overview.now.top?.caseId, isNull);
    expect(overview.isGuest, isTrue);
  });

  test('законченная анкета без дела — карточка-черновик, повода нет', () {
    const draft = LocalIntakeDraft(finished: true);
    final overview = build(const [], draft: draft);

    expect(overview.cases, [const CaseListItem.localDraft()]);
    expect(overview.now.top, isNull);
  });

  test('анкета созданного дела — без дубля, пилюля «Черновик» у дела', () {
    const draft = LocalIntakeDraft(finished: false, caseId: 'a');
    final cases = [
      summary('a', status: CaseStatus.draft, planStatus: PlanStatus.none),
    ];
    final overview = build(cases, draft: draft);

    expect(overview.cases, hasLength(1));
    expect(overview.cases.single.pill, CasePillKind.draft);
  });

  test('законченная анкета, её дело в списке — без дубля', () {
    const draft = LocalIntakeDraft(finished: true, caseId: 'a');
    final overview = build([summary('a')], draft: draft);

    expect(overview.cases, hasLength(1));
    expect(overview.cases.single.pill, isNull);
  });

  test('законченная анкета, дела нет на сервере — призрака нет', () {
    const draft = LocalIntakeDraft(finished: true, caseId: 'gone');
    final overview = build([summary('b')], draft: draft);

    expect(overview.cases.map((item) => item.summary?.id), ['b']);
  });

  test('незаконченная анкета, дела нет на сервере — карточка первой', () {
    const draft = LocalIntakeDraft(finished: false, caseId: 'gone');
    final overview = build([summary('b')], draft: draft);

    expect(overview.cases.first.isLocalDraft, isTrue);
    expect(overview.cases, hasLength(2));
  });
}
