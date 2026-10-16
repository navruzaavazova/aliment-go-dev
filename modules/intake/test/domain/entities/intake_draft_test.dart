import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

void main() {
  group('IntakeDraft', () {
    test('round trip через JSON: три состояния поля переживают перезапуск', () {
      final draft = IntakeDraft(
        step: IntakeStep.enforcement,
        completedSteps: const {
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

      expect(draft.step, IntakeStep.parties);
      expect(draft.completedSteps, isEmpty);
      expect(draft.children, isEmpty);
      expect(IntakeDraft.fromJson(draft.toJson()), draft);
    });

    test('неизвестный шаг из хранилища — первый, а не падение', () {
      final restored = IntakeDraft.fromJson(const {'step': 'situation'});

      expect(restored.step, IntakeStep.parties);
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
        const IntakeDraft(step: IntakeStep.submissions).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('дальше S4.4 с суммой и регионом — где остановился', () {
      expect(
        const IntakeDraft(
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
          completedSteps: {IntakeStep.enforcement, IntakeStep.debtor},
          enforcement: EnforcementDraft(debtAmount: 1),
        ).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('на S4.6 без суммы — тоже S4.4', () {
      expect(
        const IntakeDraft(step: IntakeStep.debtor).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('до S4.4 и на нём — как есть', () {
      for (final step in [IntakeStep.writ, IntakeStep.enforcement]) {
        expect(IntakeDraft(step: step).resumeStep, step);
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
          completedSteps: beforeDebtorStep,
          enforcement: withDebt,
        ).resumeStep,
        IntakeStep.debtor,
      );
    });

    test('анкета пройдена до AG-0025 и открыта снова — S4.6', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {...beforeDebtorStep, IntakeStep.submissions},
          enforcement: withDebt,
        ).resumeStep,
        IntakeStep.debtor,
      );
    });

    test('S4.6 пройден, пусть и пустым, — где остановился', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: {...beforeDebtorStep, IntakeStep.debtor},
          enforcement: withDebt,
        ).resumeStep,
        IntakeStep.submissions,
      );
    });

    test('без суммы долга и без S4.6 — сначала S4.4', () {
      expect(
        const IntakeDraft(
          step: IntakeStep.submissions,
          completedSteps: beforeDebtorStep,
        ).resumeStep,
        IntakeStep.enforcement,
      );
    });

    test('на S4.6 и раньше — как есть', () {
      for (final step in [IntakeStep.enforcement, IntakeStep.debtor]) {
        expect(IntakeDraft(step: step, enforcement: withDebt).resumeStep, step);
      }
    });

    test('черновик до AG-0025 без ключа debtor читается, секция пустая', () {
      final draft = IntakeDraft.fromJson(const {
        'step': 'submissions',
        'completed_steps': ['parties', 'children', 'writ', 'enforcement'],
        'enforcement': {'debt_amount': 100, 'region': '77'},
      });

      expect(draft.debtor, const DebtorDraft());
      expect(draft.step, IntakeStep.submissions);
      expect(draft.resumeStep, IntakeStep.debtor);
    });
  });
}
