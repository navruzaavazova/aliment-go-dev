import 'package:case_data/case_data.dart';
import 'package:documents/domain/document_fields.dart';
import 'package:documents/domain/entities/field_problem.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_fixture.dart';

void main() {
  MissingField field(MissingFieldKind kind, {bool isRequired = true}) =>
      MissingField(
        field: 'a.b',
        label: 'Поле',
        isRequired: isRequired,
        kind: kind,
        isTransient: false,
      );

  group('check', () {
    test('пустое обязательное — FieldEmpty, необязательное — годится', () {
      expect(
        DocumentFields.check(field(MissingFieldKind.text), '  '),
        const FieldEmpty(),
      );
      expect(
        DocumentFields.check(
          field(MissingFieldKind.text, isRequired: false),
          '',
        ),
        isNull,
      );
    });

    test('дата — только существующая дд.мм.гггг', () {
      final date = field(MissingFieldKind.date);

      expect(DocumentFields.check(date, '12.03.2020'), isNull);
      expect(DocumentFields.check(date, '31.02.2020'), const FieldBadFormat());
      expect(DocumentFields.check(date, '12.03'), const FieldBadFormat());
    });

    test('число — только цифры', () {
      final number = field(MissingFieldKind.number);

      expect(DocumentFields.check(number, '120000'), isNull);
      expect(DocumentFields.check(number, '12 000'), const FieldBadFormat());
    });

    test('multiline — текст; сверх max_length — ошибка формата (D65)', () {
      const limited = MissingField(
        field: 'complaint.new_circumstances',
        label: 'Новые обстоятельства',
        isRequired: false,
        kind: MissingFieldKind.multiline,
        isTransient: true,
        maxLength: 5,
      );

      expect(
        DocumentFields.check(field(MissingFieldKind.multiline), 'a\nb'),
        isNull,
      );
      expect(DocumentFields.check(limited, 'ёжики'), isNull);
      expect(DocumentFields.check(limited, 'ёжики!'), const FieldBadFormat());
      // Эмодзи-флаг — две кодовые точки, как считает и форматтер поля.
      expect(DocumentFields.check(limited, 'abc🇷🇺'), isNull);
      expect(DocumentFields.check(limited, 'abcd🇷🇺'), const FieldBadFormat());
      expect(
        DocumentFields.values(
          const [limited],
          const {'complaint.new_circumstances': ' a\nb '},
          transient: true,
        ),
        {'complaint.new_circumstances': 'a\nb'},
      );
    });

    test('текст и незнакомый вид — любой непустой', () {
      expect(DocumentFields.check(field(MissingFieldKind.text), 'x'), isNull);
      expect(
        DocumentFields.check(field(MissingFieldKind.unknown), 'Москва, 1'),
        isNull,
      );
    });
  });

  test('hasAllRequired — пустое необязательное не мешает', () {
    const fields = DocumentFixture.arrestFields;

    expect(DocumentFields.hasAllRequired(fields, const {}), isFalse);
    expect(
      DocumentFields.hasAllRequired(fields, const {
        'debtor_profile.known_property': ' ',
      }),
      isFalse,
    );
    expect(
      DocumentFields.hasAllRequired(fields, const {
        'debtor_profile.known_property': 'Авто',
      }),
      isTrue,
    );
  });

  group('values', () {
    const fields = [
      ...DocumentFixture.arrestFields,
      DocumentFixture.passportIssuedAt,
      DocumentFixture.snils,
      MissingField(
        field: 'debt.amount',
        label: 'Долг',
        isRequired: true,
        kind: MissingFieldKind.number,
        isTransient: false,
      ),
    ];
    const texts = {
      'debtor_profile.known_property': '  Авто  ',
      'debtor_profile.employer_name': '',
      'creditor.passport_issued_at': '12.03.2020',
      'creditor.snils': '123-456-789 01',
      'debt.amount': '120000',
    };

    test('обычные — без реквизитов и пустых, число — целое', () {
      expect(DocumentFields.values(fields, texts, transient: false), {
        'debtor_profile.known_property': 'Авто',
        'debt.amount': 120000,
      });
    });

    test('реквизиты — отдельно, дата — ISO', () {
      expect(DocumentFields.values(fields, texts, transient: true), {
        'creditor.passport_issued_at': '2020-03-12',
        'creditor.snils': '123-456-789 01',
      });
    });
  });

  test('diff — только изменённое с прошлой записи', () {
    expect(
      DocumentFields.diff(
        const {'a': 'x', 'b': 'y', 'c': 1},
        const {'a': 'x', 'b': 'old'},
      ),
      {'b': 'y', 'c': 1},
    );
  });
}
