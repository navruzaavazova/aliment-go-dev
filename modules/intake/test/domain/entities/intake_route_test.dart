import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';

void main() {
  group('IntakeRoute (D73, D84)', () {
    test('«Возбуждено», без статуса и unknown — семь шагов, статус первым', () {
      const full = [
        IntakeStep.status,
        IntakeStep.parties,
        IntakeStep.children,
        IntakeStep.writ,
        IntakeStep.enforcement,
        IntakeStep.debtor,
        IntakeStep.submissions,
      ];

      expect(IntakeRoute.of(EnforcementStatus.active).steps, full);
      expect(IntakeRoute.of(null).steps, full);
      expect(IntakeRoute.of(EnforcementStatus.unknown).steps, full);
      expect(IntakeRoute.of(EnforcementStatus.active).count, 7);
    });

    test('«Окончено» — пять шагов, без S4.6 и подач', () {
      final route = IntakeRoute.of(EnforcementStatus.closed);

      expect(route.steps, [
        IntakeStep.status,
        IntakeStep.parties,
        IntakeStep.children,
        IntakeStep.writ,
        IntakeStep.enforcement,
      ]);
      expect(route.contains(IntakeStep.debtor), isFalse);
      expect(route.last, IntakeStep.enforcement);
      // Ответ о листе вне «не возбуждено» маршрут не меняет.
      expect(IntakeRoute.of(EnforcementStatus.closed, writSent: true), route);
      expect(
        IntakeRoute.of(EnforcementStatus.active, writSent: true),
        IntakeRoute.full,
      );
    });

    // Стороны, ИД, «Подача листа»; без детей, S4.6 и подач.
    test('«Не возбуждено» + «Нет» и без ответа — четыре шага', () {
      const steps = [
        IntakeStep.status,
        IntakeStep.parties,
        IntakeStep.writ,
        IntakeStep.enforcement,
      ];

      expect(IntakeRoute.of(EnforcementStatus.notOpened).steps, steps);
      expect(
        IntakeRoute.of(EnforcementStatus.notOpened, writSent: false).steps,
        steps,
      );
      expect(IntakeRoute.of(EnforcementStatus.notOpened).count, 4);
      expect(
        IntakeRoute.notOpened.previous(IntakeStep.writ),
        IntakeStep.parties,
      );
    });

    test('«Не возбуждено» + «Да» — два шага: статус и «Подача листа»', () {
      final route = IntakeRoute.of(EnforcementStatus.notOpened, writSent: true);

      expect(route.steps, [IntakeStep.status, IntakeStep.enforcement]);
      expect(route.count, 2);
      expect(route.next(IntakeStep.status), IntakeStep.enforcement);
      expect(route.number(IntakeStep.enforcement), 2);
      expect(route.previous(IntakeStep.enforcement), IntakeStep.status);
    });

    test('номер и прогресс — по маршруту', () {
      final full = IntakeRoute.of(EnforcementStatus.active);
      final short = IntakeRoute.of(EnforcementStatus.closed);

      expect(full.number(IntakeStep.status), 1);
      expect(full.number(IntakeStep.debtor), 6);
      expect(full.progress(IntakeStep.submissions), 1);
      expect(short.number(IntakeStep.enforcement), 5);
      expect(short.progress(IntakeStep.parties), closeTo(2 / 5, 1e-9));
    });

    test('переходы: с последнего вперёд некуда, с первого назад тоже', () {
      final full = IntakeRoute.full;
      final short = IntakeRoute.closed;

      expect(full.previous(IntakeStep.status), isNull);
      expect(full.next(IntakeStep.status), IntakeStep.parties);
      expect(full.next(IntakeStep.enforcement), IntakeStep.debtor);
      expect(full.next(IntakeStep.submissions), isNull);
      expect(short.next(IntakeStep.enforcement), isNull);
      expect(short.previous(IntakeStep.enforcement), IntakeStep.writ);
    });

    test('шаг вне маршрута — как за последним', () {
      final short = IntakeRoute.closed;

      expect(short.number(IntakeStep.debtor), 5);
      expect(short.next(IntakeStep.debtor), isNull);
      expect(short.previous(IntakeStep.debtor), IntakeStep.enforcement);
    });

    test('пройдена — все шаги маршрута', () {
      final short = IntakeRoute.closed;

      expect(short.isFinished(short.steps.toSet()), isTrue);
      expect(IntakeRoute.full.isFinished(short.steps.toSet()), isFalse);
      expect(
        short.isFinished({...short.steps}..remove(IntakeStep.status)),
        isFalse,
      );
    });
  });
}
