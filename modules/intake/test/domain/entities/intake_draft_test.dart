import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

void main() {
  group('IntakeDraft', () {
    test('round trip через JSON: три состояния поля переживают перезапуск', () {
      final draft = IntakeDraft(
        step: IntakeStep.enforcement,
        completedSteps: const {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
        },
        parties: PartiesDraft(
          creditorFullName: 'Иванова Анна Петровна',
          creditorAddress: 'Москва, ул. Ленина, 1',
          debtorFullName: 'Иванов Иван Иванович',
          debtorBirthDate: FieldFilled(DateTime.parse('1988-03-12')),
          debtorAddressRegistration: 'Москва, ул. Мира, 5',
          debtorAddressActual: const FieldUnknown(),
        ),
        children: [
          ChildDraft(
            fullName: 'Иванов Пётр',
            birthDate: DateTime.parse('2018-05-01'),
          ),
          const ChildDraft(fullName: 'Иванова Мария'),
        ],
        writ: WritDraft(
          type: WritType.courtOrder,
          issuedBy: 'Судебный участок № 5',
          issuedAt: DateTime.parse('2020-02-10'),
          number: '2-123/2020',
          alimonyKind: AlimonyKind.share,
          share: '1/4',
        ),
        enforcement: const EnforcementDraft(
          status: EnforcementStatus.active,
          ospName: 'ОСП по ЦАО',
          ospAddress: 'Москва, ул. Садовая, 3',
          debtAmount: 450000,
          debtApproximate: true,
          hasCalcOrder: YesNoUnknown.no,
        ),
        submissions: [
          Submission(
            templateId: 'req_uk_157',
            submittedAt: DateTime.parse('2024-08-10'),
            deliveredAt: DateTime.parse('2024-08-14'),
            channel: SubmissionChannel.post,
            response: SubmissionResponse.refusal,
            responseAt: DateTime.parse('2024-09-02'),
            refusalKind: RefusalKind.unmotivated,
            trackingNumber: '80084512345678',
            responseDocKind: ResponseDocKind.ruling,
            responseEssence: ResponseEssence.refuseDebtCalc,
          ),
        ],
      );

      final restored = IntakeDraft.fromJson(draft.toJson());

      expect(restored, draft);
      expect(
        restored.parties.debtorAddressActual,
        const FieldUnknown<String>(),
      );
      expect(restored.enforcement.ospHeadName, const FieldEmpty<String>());
      expect(restored.children.last.birthDate, isNull);
      expect(restored.isCompleted(IntakeStep.writ), isTrue);
      expect(restored.isCompleted(IntakeStep.enforcement), isFalse);
      expect(restored.submissions.single.refusalKind, RefusalKind.unmotivated);
      expect(restored.submissions.single.trackingNumber, '80084512345678');
      expect(
        restored.submissions.single.responseEssence,
        ResponseEssence.refuseDebtCalc,
      );
    });

    test('черновик до AG-0019 без подач — пустой список, а не падение', () {
      final restored = IntakeDraft.fromJson(const {
        'step': 'submissions',
        'completed_steps': ['parties', 'children', 'writ', 'enforcement'],
      });

      expect(restored.step, IntakeStep.submissions);
      expect(restored.submissions, isEmpty);
    });

    test('пустой черновик: первый шаг, ничего не пройдено', () {
      const draft = IntakeDraft();

      expect(draft.step, IntakeStep.status);
      expect(draft.completedSteps, isEmpty);
      expect(draft.children, isEmpty);
      expect(IntakeDraft.fromJson(draft.toJson()), draft);
    });

    test('неизвестный шаг из хранилища — первый, а не падение', () {
      final restored = IntakeDraft.fromJson(const {'step': 'situation'});

      expect(restored.step, IntakeStep.status);
    });

    test('copyWith меняет только переданное', () {
      const draft = IntakeDraft(parties: PartiesDraft(creditorPhone: '+7999'));

      final moved = draft.copyWith(step: IntakeStep.writ);

      expect(moved.step, IntakeStep.writ);
      expect(moved.parties.creditorPhone, '+7999');
    });
  });

  group('ChildDraft', () {
    test('недозаполненная карточка не становится ребёнком фактов', () {
      const withoutDate = ChildDraft(fullName: 'Иванов Пётр');

      expect(withoutDate.isComplete, isFalse);
      expect(withoutDate.toChild(), isNull);
    });

    test('заполненная карточка становится ребёнком фактов', () {
      final child = ChildDraft(
        fullName: 'Иванов Пётр',
        birthDate: DateTime.parse('2018-05-01'),
      ).toChild();

      expect(child?.fullName, 'Иванов Пётр');
      expect(child?.birthDate, DateTime.parse('2018-05-01'));
    });
  });

  group('IntakeDraft.resumeStep — сумма долга и регион обязательны', () {
    test('дальше S4.4 без суммы — S4.4', () {
      expect(
        const IntakeDraft(
          completedSteps: {IntakeStep.status},
          step: IntakeStep.submissions,
        ).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('дальше S4.4 с суммой и регионом — где остановился', () {
      expect(
        const IntakeDraft(
          completedSteps: {IntakeStep.status},
          step: IntakeStep.debtor,
          enforcement: EnforcementDraft(debtAmount: 1, region: '77'),
        ).resumeStep,
        IntakeStep.debtor,
      );
    });

    test('дальше S4.4 с суммой, но без региона (до AG-0028) — S4.4', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {
            IntakeStep.status,
            IntakeStep.enforcement,
            IntakeStep.debtor,
          },
          enforcement: EnforcementDraft(debtAmount: 1),
        ).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('на S4.6 без суммы — тоже S4.4', () {
      expect(
        const IntakeDraft(
          completedSteps: {IntakeStep.status},
          step: IntakeStep.debtor,
        ).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('до S4.4 и на нём — как есть', () {
      for (final step in [IntakeStep.writ, IntakeStep.enforcement]) {
        expect(
          IntakeDraft(
            completedSteps: const {IntakeStep.status},
            step: step,
          ).resumeStep,
          step,
        );
      }
    });
  });

  group('IntakeDraft.resumeStep — возврат на S4.6 (AG-0025)', () {
    const withDebt = EnforcementDraft(debtAmount: 1, region: '77');
    const beforeDebtorStep = {
      IntakeStep.parties,
      IntakeStep.children,
      IntakeStep.writ,
      IntakeStep.enforcement,
    };

    test('черновик до AG-0025 на S4.5, S4.6 не пройден — S4.6', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {IntakeStep.status, ...beforeDebtorStep},
          enforcement: withDebt,
        ).resumeStep,
        IntakeStep.debtor,
      );
    });

    test('анкета пройдена до AG-0025 и открыта снова — S4.6', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {
            IntakeStep.status,
            ...beforeDebtorStep,
            IntakeStep.submissions,
          },
          enforcement: withDebt,
        ).resumeStep,
        IntakeStep.debtor,
      );
    });

    test('S4.6 пройден, пусть и пустым, — где остановился', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {
            IntakeStep.status,
            ...beforeDebtorStep,
            IntakeStep.debtor,
          },
          enforcement: withDebt,
        ).resumeStep,
        IntakeStep.submissions,
      );
    });

    test('без суммы долга и без S4.6 — сначала S4.4', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {IntakeStep.status, ...beforeDebtorStep},
        ).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('на S4.6 и раньше — как есть', () {
      for (final step in [IntakeStep.enforcement, IntakeStep.debtor]) {
        expect(
          IntakeDraft(
            completedSteps: const {IntakeStep.status},
            step: step,
            enforcement: withDebt,
          ).resumeStep,
          step,
        );
      }
    });

    test('черновик до AG-0025 без ключа debtor читается, секция пустая', () {
      final draft = IntakeDraft.fromJson(const {
        'step': 'submissions',
        'completed_steps': ['parties', 'children', 'writ', 'enforcement'],
        // До AG-0034 S4.4 писал статус всегда — вкладка «Возбуждено» стояла
        // по умолчанию.
        'enforcement': {'status': 'active', 'debt_amount': 100, 'region': '77'},
      });

      expect(draft.debtor, const DebtorDraft());
      expect(draft.step, IntakeStep.submissions);
      expect(draft.resumeStep, IntakeStep.debtor);
    });
  });

  group('шаг статуса и ветки (AG-0034, D73)', () {
    const closedDebt = EnforcementDraft(
      status: EnforcementStatus.closed,
      debtAmount: 0,
      region: '77',
    );

    test('старый черновик со статусом: шаг статуса пройден, шаг прежний', () {
      final draft = IntakeDraft.fromJson(const {
        'step': 'writ',
        'completed_steps': ['parties', 'children'],
        'enforcement': {'status': 'closed'},
      });

      expect(draft.isCompleted(IntakeStep.status), isTrue);
      expect(draft.resumeStep, IntakeStep.writ);
    });

    test('«не возбуждено» без ответа о листе (до AG-0048) — на шаг 1', () {
      final draft = IntakeDraft.fromJson(const {
        'step': 'writ',
        'completed_steps': ['status', 'parties', 'children'],
        'enforcement': {'status': 'not_opened'},
      });

      expect(draft.resumeStep, IntakeStep.status);
    });

    test('«не возбуждено» с ответом о листе с S4.4 (до AG-0048) — по маршруту ответа', () {
      final sent = IntakeDraft.fromJson(const {
        'step': 'writ',
        'completed_steps': ['status', 'parties', 'children'],
        'enforcement': {'status': 'not_opened', 'writ_sent': true},
      });
      final notSent = IntakeDraft.fromJson(const {
        'step': 'children',
        'completed_steps': ['status', 'parties'],
        'enforcement': {'status': 'not_opened', 'writ_sent': false},
      });

      // Шага ИД нет в маршруте «да» — последний шаг ветки.
      expect(sent.resumeStep, IntakeStep.enforcement);
      // Детей нет в маршруте «нет» — последний шаг ветки.
      expect(notSent.resumeStep, IntakeStep.enforcement);
    });

    test('«не возбуждено»: долг не обязателен, регион — только при «нет»', () {
      const noDebt = IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: true,
        ),
      );
      const noRegion = IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
        ),
      );

      expect(noDebt.resumeStep, IntakeStep.enforcement);
      expect(noDebt.route.contains(noDebt.step), isFalse);
      expect(noRegion.resumeStep, IntakeStep.enforcement);
    });

    test('смена ответа о листе: «нет» → «да» стирает стороны, ИД, ОСП и known_info, шаги уходят из пройденных', () {
      final draft = IntakeDraft(
        step: IntakeStep.enforcement,
        completedSteps: const {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.writ,
          IntakeStep.enforcement,
        },
        parties: const PartiesDraft(creditorFullName: 'Иванова Мария'),
        children: const [ChildDraft(fullName: 'Иванов Пётр')],
        writ: const WritDraft(number: 'ФС 012345678'),
        enforcement: const EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: false,
          region: '86',
          ospName: 'ОСП',
          knownInfo: 'Работает вахтой',
          debtAmount: 5000,
        ),
      );

      final changed = draft.withWritSentChanged(writSent: true);

      expect(changed.completedSteps, {
        IntakeStep.status,
        IntakeStep.enforcement,
      });
      expect(changed.parties, const PartiesDraft());
      expect(changed.writ, const WritDraft());
      expect(changed.enforcement.region, isNull);
      expect(changed.enforcement.ospName, isNull);
      expect(changed.enforcement.knownInfo, isNull);
      // Детей и долга в ветке нет — не стираются.
      expect(changed.children, draft.children);
      expect(changed.enforcement.debtAmount, 5000);
      expect(changed.route, IntakeRoute.notOpenedSent);
    });

    test('смена ответа о листе: «да» → «нет» стирает способ и дату', () {
      final draft = IntakeDraft(
        completedSteps: const {IntakeStep.status, IntakeStep.enforcement},
        enforcement: EnforcementDraft(
          status: EnforcementStatus.notOpened,
          writSent: true,
          writChannel: SubmissionChannel.post,
          writReceivedAt: DateTime(2026, 11, 12),
        ),
      );

      final changed = draft.withWritSentChanged(writSent: false);

      expect(changed.enforcement.writChannel, isNull);
      expect(changed.enforcement.writReceivedAt, isNull);
      expect(changed.completedSteps, draft.completedSteps);
      expect(changed.route, IntakeRoute.notOpened);
    });

    test('смена «возбуждено» → «не возбуждено»: дети уходят из пройденных, но не стираются; ответа о листе нет', () {
      const draft = IntakeDraft(
        completedSteps: {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.children,
          IntakeStep.writ,
        },
        children: [ChildDraft(fullName: 'Иванов Пётр')],
        enforcement: EnforcementDraft(status: EnforcementStatus.active),
      );

      final changed = draft.withStatusChanged(EnforcementStatus.notOpened);

      expect(changed.completedSteps, {
        IntakeStep.status,
        IntakeStep.parties,
        IntakeStep.writ,
      });
      expect(changed.children, draft.children);
      expect(changed.enforcement.writSent, isNull);
    });

    test('старый черновик без статуса — на шаг статуса', () {
      final draft = IntakeDraft.fromJson(const {
        'step': 'children',
        'completed_steps': ['parties'],
      });

      expect(draft.isCompleted(IntakeStep.status), isFalse);
      expect(draft.resumeStep, IntakeStep.status);
    });

    test('статус unknown из данных — не выбран, шаг статуса не пройден', () {
      final draft = IntakeDraft.fromJson(const {
        'step': 'writ',
        'enforcement': {'status': 'unknown'},
      });

      expect(draft.isCompleted(IntakeStep.status), isFalse);
      expect(draft.resumeStep, IntakeStep.status);
    });

    test('стоял на S4.6 или подачах при «окончено» — последний шаг ветки', () {
      for (final step in [IntakeStep.debtor, IntakeStep.submissions]) {
        final draft = IntakeDraft(
          step: step,
          completedSteps: const {
            IntakeStep.status,
            IntakeStep.parties,
            IntakeStep.children,
            IntakeStep.writ,
            IntakeStep.enforcement,
          },
          enforcement: closedDebt,
        );

        expect(draft.resumeStep, IntakeStep.enforcement);
      }
    });

    test('в короткой ветке S4.6 не требуется: возврата на него нет', () {
      const draft = IntakeDraft(
        step: IntakeStep.enforcement,
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
        enforcement: closedDebt,
      );

      expect(draft.resumeStep, IntakeStep.enforcement);
      expect(draft.route.count, 5);
    });

    test('смена статуса: S4.6 и подачи стираются и уходят из пройденных', () {
      final draft = IntakeDraft(
        completedSteps: const {
          IntakeStep.status,
          IntakeStep.parties,
          IntakeStep.enforcement,
          IntakeStep.debtor,
          IntakeStep.submissions,
        },
        enforcement: const EnforcementDraft(
          status: EnforcementStatus.active,
          number: '12-ИП',
          debtAmount: 1000,
        ),
        debtor: const DebtorDraft(wanted: YesNoUnknown.yes),
        submissions: [
          Submission(
            templateId: 'req_ip_status_info',
            submittedAt: DateTime(2026, 9),
            channel: SubmissionChannel.post,
          ),
        ],
      );

      final changed = draft.withStatusChanged(EnforcementStatus.closed);

      expect(changed.completedSteps, {
        IntakeStep.status,
        IntakeStep.parties,
        IntakeStep.enforcement,
      });
      expect(changed.debtor, const DebtorDraft());
      expect(changed.submissions, isEmpty);
      expect(changed.enforcement.status, EnforcementStatus.closed);
      expect(changed.enforcement.number, '12-ИП');
      expect(changed.enforcement.debtAmount, 1000);
    });

    test('смена на «возбуждено» — S4.6 и подачи остаются', () {
      const draft = IntakeDraft(
        completedSteps: {IntakeStep.status, IntakeStep.debtor},
        enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
        debtor: DebtorDraft(wanted: YesNoUnknown.no),
      );

      final changed = draft.withStatusChanged(EnforcementStatus.active);

      expect(changed.completedSteps, draft.completedSteps);
      expect(changed.debtor, draft.debtor);
    });
  });
}
