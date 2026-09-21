import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:intake/presentation/shared/intake_error.dart';

void main() {
  final today = DateTime(2026, 9, 20);

  const filled = PartiesForm(
    creditorFullName: 'Иванова Мария Сергеевна',
    creditorAddress: 'Москва, ул. Тверская, д. 12, кв. 45',
    debtorFullName: 'Иванов Павел Андреевич',
    debtorAddressRegistration: 'Москва, ул. Ленина, д. 1',
  );

  group('проверка по «Дальше»', () {
    test('пустой шаг — ошибки обязательных полей в порядке экрана', () {
      final errors = const PartiesForm().validate(today: today);

      expect(errors.keys, <PartiesField>[
        PartiesField.creditorFullName,
        PartiesField.creditorAddress,
        PartiesField.debtorFullName,
        PartiesField.debtorAddressRegistration,
      ]);
      expect(errors, <PartiesField, IntakeError>{
        PartiesField.creditorFullName: IntakeError.fullNameMissing,
        PartiesField.creditorAddress: IntakeError.correspondenceAddressMissing,
        PartiesField.debtorFullName: IntakeError.fullNameMissing,
        PartiesField.debtorAddressRegistration: IntakeError.neededForHeader,
      });
    });

    test('обязательные заполнены — ошибок нет: необязательные пустыми', () {
      expect(filled.validate(today: today), isEmpty);
    });

    test('ФИО из пробелов — не заполнено', () {
      final form = filled.withText(PartiesField.debtorFullName, '   ');

      expect(form.validate(today: today), <PartiesField, IntakeError>{
        PartiesField.debtorFullName: IntakeError.fullNameMissing,
      });
    });

    test('дата рождения: недописанная и несуществующая — «такой нет»', () {
      for (final text in <String>['12.0', '31.02.1988']) {
        final form = filled.withText(PartiesField.debtorBirthDate, text);

        expect(
          form.validate(today: today)[PartiesField.debtorBirthDate],
          IntakeError.dateInvalid,
          reason: text,
        );
      }
    });

    test('дата рождения позже сегодняшней — ошибка; сегодняшняя — нет', () {
      expect(
        filled
            .withText(PartiesField.debtorBirthDate, '21.09.2026')
            .validate(today: today)[PartiesField.debtorBirthDate],
        IntakeError.dateInFuture,
      );
      expect(
        filled
            .withText(PartiesField.debtorBirthDate, '20.09.2026')
            .validate(today: today),
        isEmpty,
      );
    });

    test('«Не знаю» у даты — не проверяется', () {
      final form = filled
          .withText(PartiesField.debtorBirthDate, '12.0')
          .withUnknown(PartiesField.debtorBirthDate, isUnknown: true);

      expect(form.validate(today: today), isEmpty);
    });

    test('телефон и почта формат не проверяют', () {
      final form = filled
          .withText(PartiesField.creditorPhone, 'не телефон')
          .withText(PartiesField.creditorEmail, 'не почта');

      expect(form.validate(today: today), isEmpty);
    });
  });

  group('«Не знаю»', () {
    test('стирает введённое и возвращает поле пустым по «Ввести»', () {
      final unknown = filled
          .withText(PartiesField.debtorAddressActual, 'Тверь')
          .withUnknown(PartiesField.debtorAddressActual, isUnknown: true);

      expect(unknown.debtorAddressActual, isEmpty);
      expect(unknown.isUnknown(PartiesField.debtorAddressActual), isTrue);

      final entered = unknown.withUnknown(
        PartiesField.debtorAddressActual,
        isUnknown: false,
      );
      expect(entered.isUnknown(PartiesField.debtorAddressActual), isFalse);
    });

    test('у обязательного поля «Не знаю» нет', () {
      expect(
        filled.withUnknown(PartiesField.debtorFullName, isUnknown: true),
        filled,
      );
    });
  });

  group('черновик', () {
    test('три состояния FieldValue: «не знаю», пусто, заполнено', () {
      final unknown = filled
          .withUnknown(PartiesField.debtorBirthDate, isUnknown: true)
          .toDraft();
      final empty = filled.toDraft();
      final value = filled
          .withText(PartiesField.debtorBirthDate, '02.04.1988')
          .withText(PartiesField.debtorAddressActual, ' Тверь ')
          .toDraft();

      expect(unknown.debtorBirthDate, const FieldUnknown<DateTime>());
      expect(empty.debtorBirthDate, const FieldEmpty<DateTime>());
      expect(empty.debtorAddressActual, const FieldEmpty<String>());
      expect(
        value.debtorBirthDate,
        FieldFilled<DateTime>(DateTime(1988, 4, 2)),
      );
      expect(value.debtorAddressActual, const FieldFilled<String>('Тверь'));
    });

    test('пробелы по краям обрезаются, пустое — null', () {
      final draft = filled
          .withText(PartiesField.creditorFullName, '  Иванова Мария  ')
          .withText(PartiesField.creditorPhone, '   ')
          .toDraft();

      expect(draft.creditorFullName, 'Иванова Мария');
      expect(draft.creditorPhone, isNull);
    });

    test('из черновика и обратно — то же самое', () {
      final draft = PartiesDraft(
        creditorFullName: 'Иванова Мария Сергеевна',
        creditorAddress: 'Москва',
        creditorPhone: '+7 916 000-00-00',
        creditorEmail: 'm.ivanova@mail.ru',
        debtorFullName: 'Иванов Павел Андреевич',
        debtorBirthDate: FieldFilled(DateTime(1988, 4, 2)),
        debtorAddressRegistration: 'Москва, ул. Ленина, д. 1',
        debtorAddressActual: const FieldUnknown(),
      );

      final form = PartiesForm.fromDraft(draft);

      expect(form.debtorBirthDate, '02.04.1988');
      expect(form.isDebtorAddressActualUnknown, isTrue);
      expect(form.toDraft(), draft);
    });

    test('подменяет только секцию сторон', () {
      const draft = IntakeDraft(
        parties: PartiesDraft(creditorFullName: 'Старое'),
      );

      final applied = filled.applyTo(draft);

      expect(applied.parties, filled.toDraft());
      expect(applied.writ, draft.writ);
      expect(applied.children, draft.children);
    });
  });
}
