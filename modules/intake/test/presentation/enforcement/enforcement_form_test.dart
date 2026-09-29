import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/shared/intake_error.dart';

void main() {
  final today = DateTime(2026, 9, 20);

  const opened = EnforcementForm(
    number: '12345/24/77001-ИП',
    openedAt: '03.06.2024',
    bailiffName: 'Смирнова А. В.',
    ospHeadName: 'Кузнецов П. Р.',
    debtAmount: '320 000',
  );

  group('статус', () {
    test('по умолчанию «Возбуждено», и оно пишется в черновик', () {
      expect(const EnforcementForm().status, EnforcementStatus.active);
      expect(
        const EnforcementForm().toDraft().status,
        EnforcementStatus.active,
      );
    });

    test('вкладки: возбуждено, не возбуждено, окончено', () {
      expect(EnforcementForm.statuses, <EnforcementStatus>[
        EnforcementStatus.active,
        EnforcementStatus.notOpened,
        EnforcementStatus.closed,
      ]);
    });

    test('состав полей по статусу', () {
      final notOpened = opened.withStatus(EnforcementStatus.notOpened);
      final closed = opened.withStatus(EnforcementStatus.closed);

      expect((opened.showsProceedings, opened.showsClosedAt), (true, false));
      expect(
        (notOpened.showsProceedings, notOpened.showsClosedAt),
        (false, false),
      );
      expect((closed.showsProceedings, closed.showsClosedAt), (true, true));
    });

    test('«Не возбуждено» стирает производство, оставляет долг', () {
      final form = opened
          .withOspHeadUnknown(isUnknown: true)
          .withStatus(EnforcementStatus.notOpened);

      expect(form.number, isEmpty);
      expect(form.openedAt, isEmpty);
      expect(form.bailiffName, isEmpty);
      expect(form.isOspHeadNameUnknown, isFalse);
      expect(form.debtAmount, '320 000');
    });

    test('«Возбуждено» после «Окончено» стирает дату окончания', () {
      final form = opened
          .withStatus(EnforcementStatus.closed)
          .withText(EnforcementField.closedAt, '01.09.2026')
          .withStatus(EnforcementStatus.active);

      expect(form.closedAt, isEmpty);
      expect(form.number, opened.number);
    });
  });

  group('проверка по «Дальше»', () {
    test('обязателен только статус — пустой шаг проходит', () {
      expect(const EnforcementForm().validate(today: today), isEmpty);
    });

    test('даты — формат и «не позже сегодняшней»', () {
      final form = opened
          .withText(EnforcementField.openedAt, '31.02.2024')
          .withStatus(EnforcementStatus.closed)
          .withText(EnforcementField.closedAt, '01.01.2027');

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.openedAt: IntakeError.dateInvalid,
        EnforcementField.closedAt: IntakeError.dateInFuture,
      });
    });

    test('сумма долга с копейками — «только цифры»', () {
      final form = opened.withText(EnforcementField.debtAmount, '320 000,50');

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.debtAmount: IntakeError.amountNotNumber,
      });
    });

    test('скрытые даты не проверяются', () {
      final form = opened
          .withText(EnforcementField.openedAt, '31.02.2024')
          .withStatus(EnforcementStatus.notOpened);

      expect(form.validate(today: today), isEmpty);
    });
  });

  group('черновик', () {
    test('возбуждено: всё, кроме даты окончания; начальник — FieldValue', () {
      final draft = opened
          .withDebtApproximate(isApproximate: true)
          .withCalcOrder(YesNoUnknown.unknown)
          .toDraft();

      expect(
        draft,
        EnforcementDraft(
          status: EnforcementStatus.active,
          number: '12345/24/77001-ИП',
          openedAt: DateTime(2024, 6, 3),
          bailiffName: 'Смирнова А. В.',
          ospHeadName: const FieldFilled('Кузнецов П. Р.'),
          debtAmount: 320000,
          debtApproximate: true,
          hasCalcOrder: YesNoUnknown.unknown,
        ),
      );
    });

    test('«Не знаю» у начальника — FieldUnknown', () {
      final draft = opened.withOspHeadUnknown(isUnknown: true).toDraft();

      expect(draft.ospHeadName, const FieldUnknown<String>());
    });

    test('«Примерная» без суммы не пишется', () {
      final draft = const EnforcementForm()
          .withDebtApproximate(isApproximate: true)
          .toDraft();

      expect(draft.debtAmount, isNull);
      expect(draft.debtApproximate, isNull);
    });

    test('не возбуждено — производство null, ОСП из черновика как есть', () {
      const stored = EnforcementDraft(
        status: EnforcementStatus.active,
        ospName: 'Тверской ОСП',
        number: '1/24',
      );

      final draft = EnforcementForm.fromDraft(stored)
          .withStatus(EnforcementStatus.notOpened)
          .toDraft();

      expect(draft.number, isNull);
      expect(draft.ospName, 'Тверской ОСП');
    });

    test('ОСП вручную: текст — в черновик, пробелы обрезаются', () {
      final draft = const EnforcementForm()
          .withText(EnforcementField.ospName, '  ОСП по ЦАО ')
          .withText(EnforcementField.ospAddress, 'Москва, ул. Садовая, 3')
          .toDraft();

      expect(draft.ospName, 'ОСП по ЦАО');
      expect(draft.ospAddress, 'Москва, ул. Садовая, 3');
    });

    test('ОСП пустой или из пробелов — null, ошибок нет', () {
      final form = const EnforcementForm().withText(
        EnforcementField.ospName,
        '   ',
      );

      expect(form.toDraft().ospName, isNull);
      expect(form.toDraft().ospAddress, isNull);
      expect(form.validate(today: DateTime(2026, 9, 29)), isEmpty);
    });

    test('ОСП переживает смену статуса в обе стороны', () {
      final form = const EnforcementForm()
          .withText(EnforcementField.ospName, 'ОСП по ЦАО')
          .withText(EnforcementField.ospAddress, 'Москва')
          .withStatus(EnforcementStatus.notOpened)
          .withStatus(EnforcementStatus.closed);

      expect(form.textOf(EnforcementField.ospName), 'ОСП по ЦАО');
      expect(form.textOf(EnforcementField.ospAddress), 'Москва');
    });

    test('из черновика и обратно — то же самое', () {
      final stored = EnforcementDraft(
        status: EnforcementStatus.closed,
        number: '12345/24/77001-ИП',
        openedAt: DateTime(2024, 6, 3),
        closedAt: DateTime(2025, 2, 11),
        ospName: 'ОСП по ЦАО',
        ospAddress: 'Москва, ул. Садовая, 3',
        bailiffName: 'Смирнова А. В.',
        ospHeadName: const FieldUnknown(),
        debtAmount: 320000,
        debtApproximate: false,
        hasCalcOrder: YesNoUnknown.no,
      );

      final form = EnforcementForm.fromDraft(stored);

      expect(form.debtAmount, '320 000');
      expect(form.toDraft(), stored);
    });

    test('подменяет только секцию производства', () {
      const saved = IntakeDraft();

      expect(opened.applyTo(saved).enforcement, opened.toDraft());
      expect(opened.applyTo(saved).writ, saved.writ);
    });
  });
}
