import 'package:flutter_test/flutter_test.dart';
import 'package:reference/domain/entities/question.dart';

void main() {
  Question question({
    QuestionType type = QuestionType.single,
    List<QuestionOption> options = const [
      QuestionOption(value: 'yes', label: 'Да'),
      QuestionOption(value: 'no', label: 'Нет'),
    ],
    List<QuestionField> fields = const [],
    QuestionFollowUp? followUp,
  }) => Question(
    id: 'q5_9',
    block: 'debtor',
    text: 'Вопрос',
    type: type,
    options: options,
    field: 'debtor_profile.sick_leave',
    fields: fields,
    followUp: followUp,
  );

  const followUp = QuestionFollowUp(
    onValue: 'yes',
    kind: QuestionFollowUpKind.yearPeriod,
  );

  group('isAnswerable', () {
    test('single и multi — да', () {
      expect(question().isAnswerable, isTrue);
      expect(question(type: QuestionType.multi).isAnswerable, isTrue);
    });

    test('fields — только с полями', () {
      expect(question(type: QuestionType.fields).isAnswerable, isFalse);
      expect(
        question(
          type: QuestionType.fields,
          fields: const [
            QuestionField(key: 'name', label: 'Название', required: true),
          ],
        ).isAnswerable,
        isTrue,
      );
    });

    test('fields с ключом другой формы ответа — нет (D66)', () {
      expect(
        question(
          type: QuestionType.fields,
          fields: const [
            QuestionField(key: 'status', label: 'Статус', required: true),
          ],
        ).isAnswerable,
        isFalse,
      );
    });

    test('single с раскрытием, которое не показать, — нет', () {
      expect(question(followUp: followUp).isAnswerable, isTrue);
      expect(
        question(
          followUp: const QuestionFollowUp(
            onValue: 'yes',
            kind: QuestionFollowUpKind.unknown,
          ),
        ).isAnswerable,
        isFalse,
      );
    });

    test('остальные и незнакомый — нет', () {
      for (final type in [
        QuestionType.text,
        QuestionType.number,
        QuestionType.date,
        QuestionType.period,
        QuestionType.region,
        QuestionType.unknown,
      ]) {
        expect(question(type: type).isAnswerable, isFalse, reason: '$type');
      }
    });
  });

  group('supportedFollowUp', () {
    test('single, известный вид, значение из вариантов — есть', () {
      expect(question(followUp: followUp).supportedFollowUp, followUp);
    });

    test('незнакомый вид — раскрытия нет', () {
      expect(
        question(
          followUp: const QuestionFollowUp(
            onValue: 'yes',
            kind: QuestionFollowUpKind.unknown,
          ),
        ).supportedFollowUp,
        isNull,
      );
    });

    test('значения нет среди вариантов — нет', () {
      expect(
        question(
          followUp: const QuestionFollowUp(
            onValue: 'maybe',
            kind: QuestionFollowUpKind.yearPeriod,
          ),
        ).supportedFollowUp,
        isNull,
      );
    });

    test('single — любой известный вид (D74)', () {
      for (final kind in [
        QuestionFollowUpKind.monthPeriod,
        QuestionFollowUpKind.date,
        QuestionFollowUpKind.text,
      ]) {
        final followUp = QuestionFollowUp(onValue: 'yes', kind: kind);

        expect(
          question(followUp: followUp).supportedFollowUp,
          followUp,
          reason: '$kind',
        );
      }
    });

    test('multi — только text (D74)', () {
      const text = QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.text,
      );

      expect(
        question(type: QuestionType.multi, followUp: text).supportedFollowUp,
        text,
      );
      expect(
        question(
          type: QuestionType.multi,
          followUp: followUp,
        ).supportedFollowUp,
        isNull,
      );
      expect(
        question(type: QuestionType.multi, followUp: followUp).isAnswerable,
        isFalse,
      );
    });

    test('textMaxLength — 300 по умолчанию', () {
      expect(followUp.textMaxLength, 300);
      expect(
        const QuestionFollowUp(
          onValue: 'yes',
          kind: QuestionFollowUpKind.text,
          maxLength: 120,
        ).textMaxLength,
        120,
      );
    });
  });
}
