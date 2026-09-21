import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_step.dart';

void main() {
  group('IntakeStep', () {
    test('пять шагов, прогресс 0,2 · 0,4 · 0,6 · 0,8 · 1', () {
      expect(IntakeStep.count, 5);
      expect(IntakeStep.values.map((step) => step.progress), [
        0.2,
        0.4,
        0.6,
        0.8,
        1.0,
      ]);
    });

    test('номер шага для подзаголовка «шаг N из 5»', () {
      expect(IntakeStep.parties.number, 1);
      expect(IntakeStep.submissions.number, 5);
    });

    test('переходы: с последнего шага вперёд некуда, с первого назад тоже', () {
      expect(IntakeStep.parties.previous, isNull);
      expect(IntakeStep.parties.next, IntakeStep.children);
      expect(IntakeStep.enforcement.next, IntakeStep.submissions);
      expect(IntakeStep.submissions.next, isNull);
      expect(IntakeStep.submissions.previous, IntakeStep.enforcement);
    });
  });
}
