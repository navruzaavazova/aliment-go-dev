import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:submissions/domain/entities/exit_step.dart';
import 'package:submissions/domain/entities/submission_item.dart';
import 'package:submissions/domain/my_submissions_builder.dart';

import '../support/submissions_fixture.dart';

void main() {
  List<String?> ids(Iterable<SubmissionItem> items) => [
    for (final item in items) item.submission.id,
  ];

  group('MySubmissionsBuilder', () {
    final data = MySubmissionsBuilder.build(
      caseEntity: SubmissionsFixture.caseEntity(),
      catalog: SubmissionsFixture.catalog,
      plan: SubmissionsFixture.plan,
    );

    test('«Активные»: срок вышел → ближайший срок → «В пути» в конце', () {
      expect(ids(data.active), [
        SubmissionsFixture.id(3), // overdue
        SubmissionsFixture.id(1), // waiting, 12.10
        SubmissionsFixture.id(2), // check, 15.10
        SubmissionsFixture.id(5), // appeal, 16.10
        SubmissionsFixture.id(4), // in_transit
      ]);
    });

    test(
      '«Активные»: ждём без срока (прокуратура) — после подач со сроком',
      () {
        final withProsecutor = MySubmissionsBuilder.build(
          caseEntity: SubmissionsFixture.caseEntity([
            SubmissionsFixture.prosecutor,
            SubmissionsFixture.waiting,
          ]),
          catalog: SubmissionsFixture.catalog,
          plan: SubmissionsFixture.plan,
        );

        expect(ids(withProsecutor.active), [
          SubmissionsFixture.id(1),
          SubmissionsFixture.id(13),
        ]);
      },
    );

    test('«С ответом»: по дате ответа, новые сверху', () {
      expect(ids(data.answered), [
        SubmissionsFixture.id(12), // уведомление 20.09
        SubmissionsFixture.id(6), // отписка 15.09
        SubmissionsFixture.id(7), // отказ 01.09
        SubmissionsFixture.id(8), // справка 25.08
        SubmissionsFixture.id(9), // выполнено 01.08
      ]);
    });

    test('«Все»: все подачи, включая sent и unknown, по дате подачи', () {
      expect(data.all, hasLength(12));
      final dates = [for (final i in data.all) i.submission.submittedAt];
      expect(dates, [...dates]..sort((a, b) => b.compareTo(a)));
      expect(
        data.active.followedBy(data.answered).map((i) => i.submission.id),
        isNot(contains(SubmissionsFixture.id(10))),
      );
    });

    test('документы и выход из каталога', () {
      final overdue = data.itemOf(SubmissionsFixture.id(3))!;

      expect(overdue.document?.title, 'Проверка имущественного положения');
      expect(overdue.exitDocument?.id, SubmissionsFixture.complaint);
    });

    test('выход в плане — шаг плана с выходом', () {
      expect(
        data.itemOf(SubmissionsFixture.id(3))!.exitStep,
        ExitStep(
          planCreatedAt: SubmissionsFixture.planCreatedAt,
          number: 3,
          title: 'Жалоба начальнику ОСП',
          deadline: SubmissionsFixture.complaintDeadline,
        ),
      );
    });

    test('выход не в плане — без шага; плана нет — без шага', () {
      expect(data.itemOf(SubmissionsFixture.id(7))!.exitStep, isNull);

      final noPlan = MySubmissionsBuilder.build(
        caseEntity: SubmissionsFixture.caseEntity(),
        catalog: SubmissionsFixture.catalog,
      );
      expect(noPlan.itemOf(SubmissionsFixture.id(3))!.exitStep, isNull);
    });

    test('только sent — «Активные» и «С ответом» пусты, «Все» нет', () {
      final sentOnly = MySubmissionsBuilder.build(
        caseEntity: SubmissionsFixture.caseEntity([SubmissionsFixture.sent]),
        catalog: SubmissionsFixture.catalog,
      );

      expect(sentOnly.active, isEmpty);
      expect(sentOnly.answered, isEmpty);
      expect(sentOnly.all, hasLength(1));
      expect(sentOnly.isEmpty, isFalse);
      expect(sentOnly.summary.defaultTab, SubmissionTab.answered);
    });

    test('подача без трека — unknown, только во «Все»', () {
      final caseEntity = SubmissionsFixture.caseEntity([]);
      final withoutTrack = Case(
        id: caseEntity.id,
        title: caseEntity.title,
        status: caseEntity.status,
        planStatus: caseEntity.planStatus,
        createdAt: caseEntity.createdAt,
        updatedAt: caseEntity.updatedAt,
        facts: Facts(
          submissions: [
            Submission(
              templateId: 'req_ip_status_info',
              submittedAt: DateTime(2026, 9),
              channel: SubmissionChannel.inPerson,
            ),
          ],
        ),
      );

      final built = MySubmissionsBuilder.build(
        caseEntity: withoutTrack,
        catalog: SubmissionsFixture.catalog,
      );

      expect(built.all.single.state, SubmissionTrackState.unknown);
      expect(built.all.single.canEdit, isFalse);
      expect(built.active, isEmpty);
    });

    test('нет подач — пусто', () {
      final empty = MySubmissionsBuilder.build(
        caseEntity: SubmissionsFixture.caseEntity([]),
        catalog: SubmissionsFixture.catalog,
      );

      expect(empty.isEmpty, isTrue);
    });
  });
}
