import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/shared/intake_error.dart';

void main() {
  final today = DateTime(2026, 9, 20);
  const punished = DebtorDraft(administrativeStatus: YesNoUnknown.yes);

  group('DebtorForm.validate', () {
    test('пустой шаг проходит — обязательных полей нет', () {
      expect(const DebtorForm().validate(today: today), isEmpty);
    });

    test('5.35.1 «да» без даты проходит — дата необязательна', () {
      expect(
        const DebtorForm(answers: punished).validate(today: today),
        isEmpty,
      );
    });

    test('дата в будущем — ошибка у поля', () {
      const form = DebtorForm(
        answers: punished,
        administrativeDate: '21.09.2026',
      );

      expect(form.validate(today: today), {
        DebtorField.administrativeDate: IntakeError.dateInFuture,
      });
    });

    test('сегодняшняя дата проходит', () {
      const form = DebtorForm(
        answers: punished,
        administrativeDate: '20.09.2026',
      );

      expect(form.validate(today: today), isEmpty);
    });

    test('несуществующая и недописанная дата — «такой нет»', () {
      for (final text in ['31.02.2024', '12.0']) {
        final form = DebtorForm(answers: punished, administrativeDate: text);

        expect(form.validate(today: today), {
          DebtorField.administrativeDate: IntakeError.dateInvalid,
        });
      }
    });

    test('ветка 5.35.1 закрыта — дату не проверяем', () {
      const form = DebtorForm(administrativeDate: '31.02.2024');

      expect(form.validate(today: today), isEmpty);
    });
  });

  group('DebtorForm — ответы и текст даты', () {
    test('из черновика: дата — текстом поля', () {
      final form = DebtorForm.fromDraft(
        DebtorDraft(
          administrativeStatus: YesNoUnknown.yes,
          administrativeDate: DateTime(2024, 2, 20),
          employment: Employment.pension,
        ),
      );

      expect(form.administrativeDate, '20.02.2024');
      expect(form.answers.employment, Employment.pension);
    });

    test('в черновик: дата разобрана, ответы как есть', () {
      const form = DebtorForm(
        answers: DebtorDraft(
          administrativeStatus: YesNoUnknown.yes,
          worksServed: WorksServed.notAssigned,
        ),
        administrativeDate: '20.02.2024',
      );

      expect(
        form.toDraft(),
        DebtorDraft(
          administrativeStatus: YesNoUnknown.yes,
          administrativeDate: DateTime(2024, 2, 20),
          worksServed: WorksServed.notAssigned,
        ),
      );
    });

    test('ветка 5.35.1 закрылась — текст даты стёрт', () {
      const form = DebtorForm(
        answers: punished,
        administrativeDate: '20.02.2024',
      );

      final closed = form.withAnswers(
        form.answers.withAdministrative(YesNoUnknown.no),
      );

      expect(closed.administrativeDate, isEmpty);
      expect(closed.toDraft().administrativeDate, isNull);
    });

    test('другой ответ текст даты не трогает', () {
      const form = DebtorForm(
        answers: punished,
        administrativeDate: '20.02.2024',
      );

      final next = form.withAnswers(
        form.answers.withEmployment(Employment.unemployed),
      );

      expect(next.administrativeDate, '20.02.2024');
    });

    test('applyTo меняет только секцию шага', () {
      const draft = IntakeDraft(
        parties: PartiesDraft(creditorFullName: 'Иванова Анна Петровна'),
      );
      const form = DebtorForm(
        answers: DebtorDraft(drivesCar: YesNoUnknown.yes),
      );

      final applied = form.applyTo(draft);

      expect(applied.debtor.drivesCar, YesNoUnknown.yes);
      expect(applied.parties, draft.parties);
      expect(applied.completedSteps, isEmpty);
    });
  });
}
