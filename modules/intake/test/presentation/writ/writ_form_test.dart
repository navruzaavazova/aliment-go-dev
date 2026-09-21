import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/writ/writ_form.dart';

void main() {
  final today = DateTime(2026, 9, 20);

  const requisites = WritForm(
    issuedBy: 'Тверской районный суд г. Москвы',
    issuedAt: '12.03.2024',
    number: 'ФС 034567891',
  );

  group('вид документа', () {
    test('по умолчанию — первая вкладка, и она пишется в черновик', () {
      expect(const WritForm().type, WritType.courtDecision);
      expect(requisites.toDraft().type, WritType.courtDecision);
    });

    test('вкладки: лист → решение суда, приказ → приказ (⏳ Q28)', () {
      expect(WritForm.types, <WritType>[
        WritType.courtDecision,
        WritType.courtOrder,
      ]);
    });

    test('незнакомый вид из данных — первая вкладка', () {
      expect(
        WritForm.fromDraft(const WritDraft(type: WritType.unknown)).type,
        WritType.courtDecision,
      );
    });
  });

  group('проверка по «Дальше»', () {
    test('пустой шаг — кем выдан, дата, вид назначения', () {
      expect(const WritForm().validate(today: today), <WritField, IntakeError>{
        WritField.issuedBy: IntakeError.neededForHeader,
        WritField.issuedAt: IntakeError.dateNeededForHeader,
        WritField.alimonyKind: IntakeError.sizeMissing,
      });
    });

    test('дата документа позже сегодняшней и несуществующая', () {
      expect(
        requisites
            .withText(WritField.issuedAt, '21.09.2026')
            .withKind(AlimonyKind.share)
            .withShare('1/4')
            .validate(today: today),
        <WritField, IntakeError>{WritField.issuedAt: IntakeError.dateInFuture},
      );
      expect(
        requisites
            .withText(WritField.issuedAt, '31.02.2024')
            .withKind(AlimonyKind.share)
            .withShare('1/4')
            .validate(today: today),
        <WritField, IntakeError>{WritField.issuedAt: IntakeError.dateInvalid},
      );
    });

    test('номер формат не проверяет', () {
      final form = requisites
          .withText(WritField.number, '!!!')
          .withKind(AlimonyKind.share)
          .withShare('1/6');

      expect(form.validate(today: today), isEmpty);
    });

    test('в долях: без доли — ошибка размера, с долей — готово', () {
      final share = requisites.withKind(AlimonyKind.share);

      expect(share.validate(today: today), <WritField, IntakeError>{
        WritField.share: IntakeError.sizeMissing,
      });
      expect(share.withShare('1/4').validate(today: today), isEmpty);
    });

    test('твёрдая: без суммы — ошибка размера, нецифры — «только цифры»', () {
      final fixed = requisites.withKind(AlimonyKind.fixed);

      expect(fixed.validate(today: today), <WritField, IntakeError>{
        WritField.fixedAmount: IntakeError.sizeMissing,
      });
      expect(
        fixed
            .withText(WritField.fixedAmount, '15 000,50')
            .validate(today: today),
        <WritField, IntakeError>{
          WritField.fixedAmount: IntakeError.amountNotNumber,
        },
      );
      expect(
        fixed.withText(WritField.fixedAmount, '15 000').validate(today: today),
        isEmpty,
      );
    });

    test('твёрдая: дата начала необязательна, но не будущая', () {
      final fixed = requisites
          .withKind(AlimonyKind.fixed)
          .withText(WritField.fixedAmount, '15 000');

      expect(
        fixed
            .withText(WritField.fixedSince, '01.01.2027')
            .validate(today: today),
        <WritField, IntakeError>{
          WritField.fixedSince: IntakeError.dateInFuture,
        },
      );
      expect(
        fixed
            .withText(WritField.fixedSince, '01.04.2024')
            .validate(today: today),
        isEmpty,
      );
    });

    test('смешанно: нужны и доля, и сумма', () {
      final mixed = requisites.withKind(AlimonyKind.mixed);

      expect(mixed.validate(today: today), <WritField, IntakeError>{
        WritField.share: IntakeError.sizeMissing,
        WritField.fixedAmount: IntakeError.sizeMissing,
      });
      expect(
        mixed
            .withShare('1/4')
            .withText(WritField.fixedAmount, '5 000')
            .validate(today: today),
        isEmpty,
      );
    });
  });

  group('смена вида назначения', () {
    final full = requisites
        .withKind(AlimonyKind.fixed)
        .withText(WritField.fixedAmount, '15 000')
        .withText(WritField.fixedSince, '01.04.2024');

    test('состав полей по виду', () {
      expect(
        (full.showsShare, full.showsAmount, full.showsFixedSince),
        (false, true, true),
      );
      final share = full.withKind(AlimonyKind.share);
      expect(
        (share.showsShare, share.showsAmount, share.showsFixedSince),
        (true, false, false),
      );
      final mixed = full.withKind(AlimonyKind.mixed);
      expect(
        (mixed.showsShare, mixed.showsAmount, mixed.showsFixedSince),
        (true, true, false),
      );
    });

    test('стирает ввод скрытых полей', () {
      final share = full.withKind(AlimonyKind.share);
      final mixed = full
          .withKind(AlimonyKind.share)
          .withShare('1/4')
          .withKind(AlimonyKind.mixed);

      expect(share.fixedAmount, isEmpty);
      expect(share.fixedSince, isEmpty);
      expect(mixed.share, '1/4');
      expect(mixed.fixedSince, isEmpty);
    });
  });

  group('черновик', () {
    test('в долях — сумма и дата уходят null (D47)', () {
      final draft = requisites
          .withKind(AlimonyKind.share)
          .withShare('1/4')
          .toDraft();

      expect(
        draft,
        WritDraft(
          type: WritType.courtDecision,
          issuedBy: 'Тверской районный суд г. Москвы',
          issuedAt: DateTime(2024, 3, 12),
          number: 'ФС 034567891',
          alimonyKind: AlimonyKind.share,
          share: '1/4',
        ),
      );
    });

    test('твёрдая — сумма целыми рублями и дата начала', () {
      final draft = requisites
          .withKind(AlimonyKind.fixed)
          .withText(WritField.fixedAmount, '15 000')
          .withText(WritField.fixedSince, '03.04.2024')
          .toDraft();

      expect(draft.fixedAmount, 15000);
      expect(draft.fixedSince, DateTime(2024, 4, 3));
      expect(draft.share, isNull);
    });

    test('смешанно — доля и сумма, дата начала null (⏳ Q29)', () {
      final draft = requisites
          .withKind(AlimonyKind.mixed)
          .withShare('1/3')
          .withText(WritField.fixedAmount, '5 000')
          .toDraft();

      expect(draft.share, '1/3');
      expect(draft.fixedAmount, 5000);
      expect(draft.fixedSince, isNull);
    });

    test('из черновика и обратно — то же самое', () {
      final draft = WritDraft(
        type: WritType.courtOrder,
        issuedBy: 'Мировой судья участка № 5',
        issuedAt: DateTime(2023, 11, 2),
        number: '2-123/2023',
        alimonyKind: AlimonyKind.fixed,
        fixedAmount: 12000,
        fixedSince: DateTime(2023, 12, 4),
      );

      final form = WritForm.fromDraft(draft);

      expect(form.fixedAmount, '12 000');
      expect(form.toDraft(), draft);
    });

    test('подменяет только секцию документа', () {
      const saved = IntakeDraft(writ: WritDraft(issuedBy: 'Старое'));

      final applied = requisites.applyTo(saved);

      expect(applied.writ.issuedBy, 'Тверской районный суд г. Москвы');
      expect(applied.parties, saved.parties);
    });
  });
}
