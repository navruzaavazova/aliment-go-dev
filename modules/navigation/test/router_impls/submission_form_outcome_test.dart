import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:documents/documents.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/document_router_impl.dart';
import 'package:navigation/router_impls/my_submissions_router_impl.dart';
import 'package:submissions/submissions.dart';

final _case = Case(
  id: 'case-1',
  title: 'Дело',
  status: CaseStatus.active,
  planStatus: PlanStatus.actual,
  createdAt: DateTime.utc(2026, 9),
  updatedAt: DateTime.utc(2026, 10),
  facts: const Facts(),
);

final _submission = Submission(
  templateId: 'req_calc',
  submittedAt: DateTime(2026, 10),
  channel: SubmissionChannel.inPerson,
);

/// Итог формы S4.5b в тип экрана: типы `intake` в модули экранов
/// не попадают (AG-0022, AG-0023, AG-0031).
void main() {
  group('«Мои подачи»', () {
    SubmissionsFormOutcome? map(SubmissionFormResult? result) =>
        MySubmissionsRouterImpl.outcomeOf(result);

    test('добавлена или изменена — дело из ответа', () {
      expect(
        map(SubmissionAdded(_case, submission: _submission)),
        SubmissionsCaseChanged(_case),
      );
      expect(map(SubmissionUpdated(_case)), SubmissionsCaseChanged(_case));
    });

    test('удалена — SubmissionsSubmissionRemoved', () {
      expect(
        map(SubmissionRemoved(_case)),
        SubmissionsSubmissionRemoved(_case),
      );
    });

    test('подачи или дела нет', () {
      expect(map(const SubmissionGone()), const SubmissionsSubmissionGone());
      expect(map(const SubmissionCaseGone()), const SubmissionsCaseGone());
    });

    test('409 case_archived — SubmissionsCaseArchived (Д-112)', () {
      expect(
        map(const SubmissionCaseArchived()),
        const SubmissionsCaseArchived(),
      );
    });

    test('анкетные итоги и «назад» — null', () {
      expect(map(SubmissionSaved(_submission)), isNull);
      expect(map(const SubmissionDeleted()), isNull);
      expect(map(null), isNull);
    });
  });

  group('S9', () {
    MarkSubmissionOutcome? map(SubmissionFormResult? result) =>
        DocumentRouterImpl.outcomeOf(result);

    test('добавлена — SubmissionMarked с подачей', () {
      expect(
        map(SubmissionAdded(_case, submission: _submission)),
        SubmissionMarked(_case, submission: _submission),
      );
    });

    test('дела нет — SubmissionMarkCaseGone', () {
      expect(map(const SubmissionCaseGone()), const SubmissionMarkCaseGone());
    });

    test('409 case_archived — SubmissionMarkCaseArchived (Д-112)', () {
      expect(
        map(const SubmissionCaseArchived()),
        const SubmissionMarkCaseArchived(),
      );
    });

    test('прочие итоги и «назад» — null', () {
      expect(map(SubmissionUpdated(_case)), isNull);
      expect(map(SubmissionRemoved(_case)), isNull);
      expect(map(const SubmissionGone()), isNull);
      expect(map(null), isNull);
    });
  });
}
