import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_step.dart';

void main() {
  group('IntakeStep', () {
    test('шесть шагов, «О должнике» пятым — перед подачами (D64)', () {
      expect(IntakeStep.count, 6);
      expect(IntakeStep.values, [
        IntakeStep.parties,
        IntakeStep.children,
        IntakeStep.writ,
        IntakeStep.enforcement,
        IntakeStep.debtor,
        IntakeStep.submissions,
      ]);
    });

    test('прогресс — шестыми долями, на последнем шаге 1', () {
      expect(IntakeStep.parties.progress, closeTo(1 / 6, 1e-9));
      expect(IntakeStep.debtor.progress, closeTo(5 / 6, 1e-9));
      expect(IntakeStep.submissions.progress, 1);
    });

    test('номер шага для подзаголовка «шаг N из 6»', () {
      expect(IntakeStep.parties.number, 1);
      expect(IntakeStep.debtor.number, 5);
      expect(IntakeStep.submissions.number, 6);
    });

    test('переходы: с последнего шага вперёд некуда, с первого назад тоже', () {
      expect(IntakeStep.parties.previous, isNull);
      expect(IntakeStep.parties.next, IntakeStep.children);
      expect(IntakeStep.enforcement.next, IntakeStep.debtor);
      expect(IntakeStep.debtor.next, IntakeStep.submissions);
      expect(IntakeStep.debtor.previous, IntakeStep.enforcement);
      expect(IntakeStep.submissions.next, isNull);
      expect(IntakeStep.submissions.previous, IntakeStep.debtor);
    });
  });
}
