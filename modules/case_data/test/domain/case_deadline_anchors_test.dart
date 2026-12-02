import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/case_deadline_anchors.dart';
import 'package:case_data/domain/entities/raw_facts.dart';
import 'package:flutter_test/flutter_test.dart';

/// Даты отсчёта сроков из ответов спецблоков (D83, D89): `last_reply`
/// (q22_3), `arrest_imposed` (q12_7), `appraisal_done` (q12_8),
/// `ruling_received` (q15_3).
void main() {
  group('CaseDeadlineAnchors.dateOf', () {
    RawFacts factsWith(Object? lastReply) => RawFacts({
      'blocks': {
        'admin_claim': {'last_reply': lastReply},
      },
    });

    test('«Да» с датой — дата, день без времени', () {
      expect(
        CaseDeadlineAnchors.dateOf(
          factsWith({'status': 'yes', 'date': '2026-11-06T15:30:00'}),
          CaseDeadlineAnchors.lastReplyPath,
        ),
        DateTime(2026, 11, 6),
      );
    });

    test('«Нет», «Не знаю», без даты, кривая дата, не объект — null', () {
      for (final answer in <Object?>[
        {'status': 'no', 'date': null},
        {'status': 'unknown', 'date': null},
        {'status': 'yes', 'date': null},
        {'status': 'yes', 'date': 'вчера'},
        {'status': 'yes', 'date': 20261106},
        null,
        'yes',
      ]) {
        expect(
          CaseDeadlineAnchors.dateOf(
            factsWith(answer),
            CaseDeadlineAnchors.lastReplyPath,
          ),
          isNull,
          reason: '$answer',
        );
      }
    });

    test('ветки нет — null', () {
      expect(
        CaseDeadlineAnchors.dateOf(
          RawFacts.empty,
          CaseDeadlineAnchors.lastReplyPath,
        ),
        isNull,
      );
    });
  });

  group('CaseDeadlineAnchors.of', () {
    test('все четыре даты — каждая из своего ответа', () {
      const facts = RawFacts({
        'blocks': {
          'admin_claim': {
            'last_reply': {'status': 'yes', 'date': '2026-11-06'},
          },
          'arrest_sale': {
            'arrest_imposed': {'status': 'yes', 'date': '2026-10-15'},
            'appraisal_done': {'status': 'yes', 'date': '2026-11-20'},
          },
          'koap_5_35_1': {
            'ruling_received': {'status': 'yes', 'date': '2026-12-01'},
          },
        },
      });

      expect(
        CaseDeadlineAnchors.of(facts),
        DeadlineAnchors(
          lastReply: DateTime(2026, 11, 6),
          arrestImposed: DateTime(2026, 10, 15),
          appraisalDone: DateTime(2026, 11, 20),
          rulingReceived: DateTime(2026, 12),
        ),
      );
    });

    test('арест «Нет» — оценки нет, даже если старая дата осталась', () {
      // Скрытое стирает ход по кнопке (null, D89); защита — от старых данных.
      const facts = RawFacts({
        'blocks': {
          'arrest_sale': {
            'arrest_imposed': {'status': 'no', 'date': null},
            'appraisal_done': {'status': 'yes', 'date': '2026-11-20'},
          },
        },
      });

      expect(CaseDeadlineAnchors.of(facts), const DeadlineAnchors());
    });

    test('арест «Да» без даты — оценка считается', () {
      const facts = RawFacts({
        'blocks': {
          'arrest_sale': {
            'arrest_imposed': {'status': 'yes', 'date': null},
            'appraisal_done': {'status': 'yes', 'date': '2026-11-20'},
          },
        },
      });

      expect(
        CaseDeadlineAnchors.of(facts),
        DeadlineAnchors(appraisalDone: DateTime(2026, 11, 20)),
      );
    });

    test('фактов нет — все даты null', () {
      expect(CaseDeadlineAnchors.of(RawFacts.empty), const DeadlineAnchors());
    });
  });
}
