import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/history_timeline.dart';

import '../support/history_fixture.dart';

void main() {
  group('HistoryTimeline.days', () {
    test('по дням, новые сверху; внутри дня — новые сверху', () {
      final days = HistoryTimeline.days([
        ...HistoryFixture.secondPage,
        ...HistoryFixture.firstPage,
      ]);

      // 30 октября — только ход: дня нет.
      expect(days.map((day) => day.date), [
        DateTime(2026, 10, 28),
        DateTime(2026, 10, 14),
        DateTime(2026, 10, 10),
      ]);
      expect(days[1].items.map((item) => item.id), [
        'ev-plan-2',
        'ev-submission',
      ]);
      expect(days.last.items.map((item) => item.id), [
        'ev-plan-1',
        'ev-created',
      ]);
    });

    test('ходов в ленте нет (D79)', () {
      final days = HistoryTimeline.days([
        ...HistoryFixture.firstPage,
        ...HistoryFixture.secondPage,
      ]);

      expect(days.expand((day) => day.items).whereType<HistoryTurn>(), isEmpty);
    });

    test('день из одних ходов исчезает', () {
      // `ev-turn-3` — единственное событие 30 октября.
      final days = HistoryTimeline.days(HistoryFixture.firstPage);

      expect(
        days.map((day) => day.date),
        isNot(contains(DateTime(2026, 10, 30))),
      );
      expect(days.first.date, DateTime(2026, 10, 28));
    });

    test('подачи дня — одна строка: сумма, каналы, id и время поздней', () {
      final days = HistoryTimeline.days(HistoryFixture.firstPage);

      final submission = days[1].items.whereType<HistorySubmission>().single;
      expect(submission.id, 'ev-submission');
      expect(
        submission.at,
        HistoryFixture.today.subtract(const Duration(days: 16, hours: 2)),
      );
      expect(submission.count, 7);
      expect(submission.channels, {
        SubmissionChannel.inPerson,
        SubmissionChannel.post,
      });
    });

    test('склейка не зависит от порядка во входе; другие дни — отдельно', () {
      final day = DateTime(2026, 10, 14);
      HistorySubmission submission(String id, int hour, SubmissionChannel c) =>
          HistorySubmission(
            id: id,
            at: day.add(Duration(hours: hour)),
            count: 1,
            channels: {c},
          );

      final days = HistoryTimeline.days([
        submission('a', 9, SubmissionChannel.post),
        submission('b', 15, SubmissionChannel.unknown),
        submission('c', 12, SubmissionChannel.post),
        HistorySubmission(
          id: 'other-day',
          at: day.subtract(const Duration(hours: 1)),
          count: 3,
          channels: const {SubmissionChannel.inPerson},
        ),
      ]);

      expect(days, hasLength(2));
      final merged = days.first.items.single as HistorySubmission;
      expect(merged.id, 'b');
      expect(merged.count, 3);
      expect(merged.channels, {
        SubmissionChannel.post,
        SubmissionChannel.unknown,
      });
      expect((days.last.items.single as HistorySubmission).count, 3);
    });

    test('порядок внутри дня — по времени склеенной подачи', () {
      final day = DateTime(2026, 10, 14);
      final days = HistoryTimeline.days([
        HistorySubmission(
          id: 'early',
          at: day.add(const Duration(hours: 9)),
          count: 1,
          channels: const {SubmissionChannel.inPerson},
        ),
        HistoryResponse(
          id: 'response',
          at: day.add(const Duration(hours: 12)),
          submissionId: 'sub-1',
          templateId: 'pet_arrest_accounts_property',
          response: SubmissionResponse.refusal,
        ),
        HistorySubmission(
          id: 'late',
          at: day.add(const Duration(hours: 15)),
          count: 1,
          channels: const {SubmissionChannel.post},
        ),
      ]);

      expect(days.single.items.map((item) => item.id), ['late', 'response']);
    });

    test('день — по местному времени, а не по UTC', () {
      final late = HistoryCaseCreated(
        id: 'ev',
        at: DateTime(2026, 10, 30, 23, 30),
      );

      expect(HistoryTimeline.days([late]).single.date, DateTime(2026, 10, 30));
    });

    test('пусто — дней нет', () {
      expect(HistoryTimeline.days(const []), isEmpty);
    });
  });

  group('HistoryTimeline.append (D80, ⏳ Q69)', () {
    HistoryDocumentsPrepared prepared(Duration shift) =>
        HistoryDocumentsPrepared(
          id: HistoryFixture.preparedOne.id,
          at: HistoryFixture.preparedOne.at.add(shift),
          templateIds: HistoryFixture.preparedOne.templateIds,
        );

    test('разные id — страница дописывается как есть', () {
      expect(
        HistoryTimeline.append(
          HistoryFixture.firstPage,
          HistoryFixture.secondPage,
        ),
        [...HistoryFixture.firstPage, ...HistoryFixture.secondPage],
      );
    });

    test('дубль на следующей странице — одна строка, с поздним at', () {
      final later = prepared(const Duration(hours: 3));

      final items = HistoryTimeline.append(HistoryFixture.firstPage, [
        later,
        ...HistoryFixture.secondPage,
      ]);

      expect(items.where((item) => item.id == later.id).single, same(later));
      expect(
        items,
        hasLength(
          HistoryFixture.firstPage.length + HistoryFixture.secondPage.length,
        ),
      );
      final rows = HistoryTimeline.days(items).expand((day) => day.items);
      expect(rows.where((item) => item.id == later.id).single, same(later));
    });

    test('дубль с прежним или ранним at — остаётся загруженное', () {
      for (final shift in [Duration.zero, const Duration(hours: -3)]) {
        final items = HistoryTimeline.append(HistoryFixture.firstPage, [
          prepared(shift),
        ]);

        expect(items, HistoryFixture.firstPage);
        expect(
          items
              .where((item) => item.id == HistoryFixture.preparedOne.id)
              .single,
          same(HistoryFixture.preparedOne),
        );
      }
    });
  });

  group('HistoryTimeline.currentPlan', () {
    test('текущая версия — с номером и ходом', () {
      final current = HistoryTimeline.currentPlan(HistoryFixture.firstPage);

      expect(current?.version, 2);
      expect(current?.turnId, 'mock-ready-v2');
    });

    test('плана нет — null', () {
      expect(HistoryTimeline.currentPlan([HistoryFixture.created]), isNull);
    });
  });

  group('HistoryTimeline.isDraft (SPEC §4)', () {
    test('только «Дело создано» и страниц больше нет — черновик', () {
      expect(
        HistoryTimeline.isDraft([HistoryFixture.created], hasMore: false),
        isTrue,
      );
    });

    test('есть ещё страница — не известно, подписи нет', () {
      expect(
        HistoryTimeline.isDraft([HistoryFixture.created], hasMore: true),
        isFalse,
      );
    });

    test('ход был — не черновик, хоть в ленте его и нет', () {
      expect(
        HistoryTimeline.isDraft(HistoryFixture.secondPage, hasMore: false),
        isFalse,
      );
    });

    test('ход со stop без плана — не черновик: лента — «Дело создано»', () {
      final items = [
        HistoryTurn(
          id: 'ev-turn',
          at: HistoryFixture.today,
          digest: HistoryFixture.digest(index: 1, status: TurnStatus.stop),
          clarifications: const [],
        ),
        HistoryFixture.created,
      ];

      expect(HistoryTimeline.isDraft(items, hasMore: false), isFalse);
      expect(HistoryTimeline.days(items).expand((day) => day.items), [
        HistoryFixture.created,
      ]);
    });
  });
}
