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

      expect(days.map((day) => day.date), [
        DateTime(2026, 10, 30),
        DateTime(2026, 10, 28),
        DateTime(2026, 10, 14),
        DateTime(2026, 10, 10),
      ]);
      expect(days[2].items.map((item) => item.id), [
        'ev-plan-2',
        'ev-turn-2',
        'ev-submission',
      ]);
      expect(days.last.items.map((item) => item.id), [
        'ev-plan-1',
        'ev-turn-1',
        'ev-created',
      ]);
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

    test('ход был — не черновик', () {
      expect(
        HistoryTimeline.isDraft(HistoryFixture.secondPage, hasMore: false),
        isFalse,
      );
    });
  });
}
