import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_state_resolver.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/cases_fixture.dart';

void main() {
  final today = DateTime(2026, 10, 20);

  CaseState resolve(CaseSummary value, {LocalIntakeDraft? draft}) =>
      CaseStateResolver.resolve(value, draft: draft, today: today);

  group('Главное состояние — строки SPEC §1', () {
    test('1–6 — по next_action сервера', () {
      const kinds = {
        NextActionKind.responseOverdue: CaseStateKind.overdue,
        NextActionKind.appealRunning: CaseStateKind.appeal,
        NextActionKind.stop: CaseStateKind.stop,
        NextActionKind.missingData: CaseStateKind.needsFields,
        NextActionKind.readyToSubmit: CaseStateKind.ready,
        NextActionKind.planStale: CaseStateKind.planStale,
      };

      for (final MapEntry(:key, :value) in kinds.entries) {
        expect(resolve(summary('a', kind: key)).kind, value, reason: '$key');
      }
    });

    test('идёт разбор — analyzing, поводы от плана отброшены (Д-93)', () {
      for (final kind in [
        NextActionKind.stop,
        NextActionKind.missingData,
        NextActionKind.readyToSubmit,
        NextActionKind.planStale,
      ]) {
        final state = resolve(
          summary(
            'a',
            kind: kind,
            activeTurnId: 'turn-2',
            digest: digest(missingData: 2, readyToSubmit: 1, appeals: 1),
          ),
        );

        expect(state.kind, CaseStateKind.analyzing, reason: '$kind');
        expect(state.counters, isEmpty);
      }
    });

    test('идёт разбор и срок вышел — overdue, счётчиков плана нет', () {
      final state = resolve(
        summary(
          'a',
          kind: NextActionKind.responseOverdue,
          activeTurnId: 'turn-2',
          digest: digest(missingData: 2, appeals: 1, awaitingReply: 1),
        ),
      );

      expect(state.kind, CaseStateKind.overdue);
      expect(state.counters, const [
        CaseCounter(CaseCounterKind.appeals, 1),
        CaseCounter(CaseCounterKind.awaitingReply, 1),
      ]);
    });

    test('повода нет, есть ждущие подачи — awaitingReply', () {
      final state = resolve(summary('a', digest: digest(awaitingReply: 2)));

      expect(state.kind, CaseStateKind.awaitingReply);
      expect(state.counters, isEmpty);
    });

    test('повода нет, план устарел — planStale, как в AG-0029', () {
      expect(
        resolve(summary('a', planStatus: PlanStatus.stale)).kind,
        CaseStateKind.planStale,
      );
    });

    test('незнакомый kind — повода нет', () {
      final state = resolve(summary('a', kind: NextActionKind.unknown));

      expect(state.kind, isNull);
      expect(state.counters, isEmpty);
    });

    test('черновик выше «ничего», но ниже ожидания', () {
      expect(
        resolve(summary('a', status: CaseStatus.draft)).kind,
        CaseStateKind.draft,
      );
      expect(
        resolve(
          summary(
            'a',
            status: CaseStatus.draft,
            digest: digest(awaitingReply: 1),
          ),
        ).kind,
        CaseStateKind.awaitingReply,
      );
    });
  });

  group('Черновик (SPEC §1 #8, Д-98, Д-102)', () {
    final draftCase = summary(
      'a',
      status: CaseStatus.draft,
      planStatus: PlanStatus.none,
    );

    test('анкета на устройстве — шаг', () {
      final state = resolve(
        draftCase,
        draft: const LocalIntakeDraft(finished: false, step: 2, caseId: 'a'),
      );

      expect(state.draftVariant, DraftVariant.step);
      expect(state.draftStep, const IntakeProgress(step: 2, total: 7));
    });

    test('анкеты на устройстве нет или она другого дела — «на другом»', () {
      expect(resolve(draftCase).draftVariant, DraftVariant.elsewhere);
      expect(
        resolve(
          draftCase,
          draft: const LocalIntakeDraft(finished: false, caseId: 'b'),
        ).draftVariant,
        DraftVariant.elsewhere,
      );
    });

    test('анкета закончена, плана нет — «плана нет» (Д-102)', () {
      final state = resolve(
        draftCase,
        draft: const LocalIntakeDraft(finished: true, step: 6, caseId: 'a'),
      );

      expect(state.draftVariant, DraftVariant.noPlan);
      expect(state.draftStep, isNull);
    });

    test('у черновика счётчиков нет', () {
      expect(
        resolve(
          summary('a', status: CaseStatus.draft, digest: digest(appeals: 1)),
        ).counters,
        isEmpty,
      );
    });
  });

  group('Выход (Д-96, Д-97)', () {
    test('отказ со сроком — refusal, срок идёт', () {
      final state = resolve(
        summary('a', action: appeal(dueAt: DateTime(2026, 10, 22))),
      );

      expect(state.appealExit, AppealExit.refusal);
      expect(state.appealDeadline, AppealDeadline.running);
    });

    test('последний день срока — сегодня: ещё идёт', () {
      expect(
        resolve(summary('a', action: appeal(dueAt: today))).appealDeadline,
        AppealDeadline.running,
      );
    });

    test('срок раньше сегодня — истёк', () {
      expect(
        resolve(summary('a', action: appeal(dueAt: DateTime(2026, 10, 19))))
            .appealDeadline,
        AppealDeadline.expired,
      );
    });

    test('без срока — none: отказ по 157 УК и отписка', () {
      expect(
        resolve(summary('a', action: appeal())).appealDeadline,
        AppealDeadline.none,
      );
    });

    test('справка и уведомление — как отписка; незнакомое — отказ', () {
      const exits = {
        ExitReason.ruling: AppealExit.ruling,
        ExitReason.formalReply: AppealExit.formalReply,
        ExitReason.certificate: AppealExit.formalReply,
        ExitReason.notice: AppealExit.formalReply,
        ExitReason.refusal: AppealExit.refusal,
        ExitReason.unknown: AppealExit.refusal,
      };

      for (final MapEntry(:key, :value) in exits.entries) {
        expect(
          resolve(summary('a', action: appeal(reason: key))).appealExit,
          value,
          reason: '$key',
        );
      }
    });
  });

  group('Вид подписи выхода — appealVariant (ревью)', () {
    AppealVariant? variant(NextAction action) =>
        resolve(summary('a', action: action)).appealVariant;

    test('истёк срок — expired при любом виде', () {
      expect(
        variant(
          appeal(reason: ExitReason.formalReply, dueAt: DateTime(2026, 10, 2)),
        ),
        AppealVariant.expired,
      );
    });

    test('отписка со сроком — всё равно отписка', () {
      expect(
        variant(
          appeal(reason: ExitReason.notice, dueAt: DateTime(2026, 10, 25)),
        ),
        AppealVariant.formalReply,
      );
    });

    test('идёт срок — отказ или определение; без срока — noDeadline', () {
      expect(
        variant(appeal(dueAt: DateTime(2026, 10, 25))),
        AppealVariant.refusal,
      );
      expect(
        variant(
          appeal(reason: ExitReason.ruling, dueAt: DateTime(2026, 10, 25)),
        ),
        AppealVariant.ruling,
      );
      expect(variant(appeal()), AppealVariant.noDeadline);
      expect(
        variant(appeal(reason: ExitReason.ruling)),
        AppealVariant.noDeadline,
      );
    });

    test('не выход — null', () {
      expect(
        resolve(summary('a', kind: NextActionKind.stop)).appealVariant,
        isNull,
      );
    });
  });

  group('Счётчики (SPEC §2, Д-95)', () {
    test('по приоритету, не больше двух, главное — не счётчик', () {
      final state = resolve(
        summary(
          'a',
          kind: NextActionKind.missingData,
          planStatus: PlanStatus.stale,
          digest: digest(
            appeals: 1,
            missingData: 3,
            readyToSubmit: 2,
            awaitingReply: 1,
          ),
        ),
      );

      expect(state.counters, const [
        CaseCounter(CaseCounterKind.appeals, 1),
        CaseCounter(CaseCounterKind.ready, 2),
      ]);
    });

    test('план устарел — счётчик без числа', () {
      final state = resolve(
        summary(
          'a',
          kind: NextActionKind.missingData,
          planStatus: PlanStatus.stale,
          digest: digest(missingData: 3),
        ),
      );

      expect(state.counters, const [CaseCounter(CaseCounterKind.planStale)]);
    });

    test('у stop счётчиков нет', () {
      expect(
        resolve(
          summary(
            'a',
            kind: NextActionKind.stop,
            digest: digest(awaitingReply: 2),
          ),
        ).counters,
        isEmpty,
      );
    });

    test('у выхода — без счётчика жалоб, остальные есть', () {
      final state = resolve(
        summary(
          'a',
          action: appeal(dueAt: DateTime(2026, 10, 22)),
          digest: digest(appeals: 2, awaitingReply: 3),
        ),
      );

      expect(state.counters, const [
        CaseCounter(CaseCounterKind.awaitingReply, 3),
      ]);
    });
  });

  group('Пилюля S3 — ofCase (П-2)', () {
    test('ждём ответ — по трекам подач', () {
      final value = Case(
        id: 'case-1',
        title: 'Дело',
        status: CaseStatus.active,
        planStatus: PlanStatus.actual,
        createdAt: DateTime.utc(2026, 9),
        updatedAt: DateTime.utc(2026, 10),
        facts: const Facts(),
        submissionTracks: const [
          SubmissionTrack(
            submissionId: 's-1',
            state: SubmissionTrackState.inTransit,
            deadlineKind: TrackDeadlineKind.none,
            exitInPlan: false,
          ),
        ],
      );

      final state = CaseStateResolver.ofCase(value, draft: null, today: today);

      expect(state.kind, CaseStateKind.awaitingReply);
      expect(state.counters, isEmpty);
    });

    test(
      'ждём без срока (прокуратура, AG-0054) — «Ждём ответ», не просрочка',
      () {
        final value = Case(
          id: 'case-1',
          title: 'Дело',
          status: CaseStatus.active,
          planStatus: PlanStatus.actual,
          createdAt: DateTime.utc(2026, 9),
          updatedAt: DateTime.utc(2026, 10),
          facts: const Facts(),
          submissionTracks: const [
            SubmissionTrack(
              submissionId: 's-1',
              state: SubmissionTrackState.waiting,
              deadlineKind: TrackDeadlineKind.none,
              exitInPlan: false,
            ),
          ],
        );

        final state = CaseStateResolver.ofCase(
          value,
          draft: null,
          today: today,
        );

        expect(state.kind, CaseStateKind.awaitingReply);
        expect(state.appealDeadline, isNull);
      },
    );

    test('выход — вид из next_action', () {
      final state = CaseStateResolver.ofCase(
        caseEntity(nextAction: appeal(reason: ExitReason.ruling)),
        draft: null,
        today: today,
      );

      expect(state.kind, CaseStateKind.appeal);
      expect(state.appealExit, AppealExit.ruling);
    });
  });
}
