import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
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
        caseId: '0aa00009-0000-4000-8000-000000000001',
        step: IntakeStep.enforcement,
        hasPendingChanges: true,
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
          debtAmount: 450000,
          debtApproximate: true,
          hasCalcOrder: YesNoUnknown.no,
        ),
      );

      final restored = IntakeDraft.fromJson(draft.toJson());

      expect(restored, draft);
      expect(
        restored.parties.debtorAddressActual,
        const FieldUnknown<String>(),
      );
      expect(restored.enforcement.ospHeadName, const FieldEmpty<String>());
      expect(restored.children.last.birthDate, isNull);
    });

    test('пустой черновик: первый шаг, нечего отправлять, дела ещё нет', () {
      const draft = IntakeDraft();

      expect(draft.step, IntakeStep.parties);
      expect(draft.caseId, isNull);
      expect(draft.hasPendingChanges, isFalse);
      expect(draft.children, isEmpty);
      expect(IntakeDraft.fromJson(draft.toJson()), draft);
    });

    test('неизвестный шаг из хранилища — первый, а не падение', () {
      final restored = IntakeDraft.fromJson(const {'step': 'situation'});

      expect(restored.step, IntakeStep.parties);
    });

    test('copyWith меняет только переданное', () {
      const draft = IntakeDraft(parties: PartiesDraft(creditorPhone: '+7999'));

      final synced = draft.copyWith(caseId: 'case-1', hasPendingChanges: false);

      expect(synced.caseId, 'case-1');
      expect(synced.hasPendingChanges, isFalse);
      expect(synced.parties.creditorPhone, '+7999');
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
}
