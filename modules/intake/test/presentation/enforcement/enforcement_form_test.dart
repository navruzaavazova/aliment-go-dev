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
    region: '77',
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

    test('статус черновика: нет или unknown — как «Возбуждено» (D73)', () {
      expect(
        EnforcementForm.statusOf(const EnforcementDraft()),
        EnforcementStatus.active,
      );
      expect(
        EnforcementForm.statusOf(
          const EnforcementDraft(status: EnforcementStatus.unknown),
        ),
        EnforcementStatus.active,
      );
      expect(
        EnforcementForm.statusOf(
          const EnforcementDraft(status: EnforcementStatus.closed),
        ),
        EnforcementStatus.closed,
      );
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
      // Начальник ОСП — в «Подаче листа» при «нет» (D84).
      expect(form.isOspHeadNameUnknown, isTrue);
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
    test('регион и сумма долга обязательны — ошибки в порядке экрана', () {
      expect(
        const EnforcementForm().validate(today: today),
        <EnforcementField, IntakeError>{
          EnforcementField.region: IntakeError.regionMissing,
          EnforcementField.debtAmount: IntakeError.debtAmountRequired,
        },
      );
    });

    test('с регионом и суммой пустой шаг проходит', () {
      expect(
        const EnforcementForm(
          region: '77',
          debtAmount: '1',
        ).validate(today: today),
        isEmpty,
      );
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
          region: '77',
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
      expect(
        form
            .withText(EnforcementField.debtAmount, '1')
            .withRegion('77')
            .validate(today: DateTime(2026, 9, 29)),
        isEmpty,
      );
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
        inFsspDatabase: YesNoUnknown.no,
        region: '77',
        debtPeriodFrom: DateTime(2023),
        debtPeriodToToday: true,
        hasCalcOrder: YesNoUnknown.no,
        calcRequested: YesNoUnknown.yes,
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

  group('ФССП и регион', () {
    test('«Проверяли на сайте ФССП» — при возбуждённом и оконченном', () {
      expect(opened.showsFsspCheck, isTrue);
      expect(
        opened.withStatus(EnforcementStatus.closed).showsFsspCheck,
        isTrue,
      );
      expect(
        opened.withStatus(EnforcementStatus.notOpened).showsFsspCheck,
        isFalse,
      );
    });

    test('«Не возбуждено» стирает ответ о ФССП, регион остаётся', () {
      final form = opened
          .withFsspChecked(YesNoUnknown.yes)
          .withRegion('77')
          .withStatus(EnforcementStatus.notOpened)
          .withStatus(EnforcementStatus.active);

      expect(form.inFsspDatabase, isNull);
      expect(form.region, '77');
      expect(form.toDraft().inFsspDatabase, isNull);
    });

    test('регион сбрасывается, ОСП при этом не трогается', () {
      final form = opened
          .withText(EnforcementField.ospName, 'ОСП по ЦАО')
          .withRegion('77')
          .withRegion(null);

      expect(form.region, isNull);
      expect(form.ospName, 'ОСП по ЦАО');
    });

    test('регион обязателен при любом статусе (D67)', () {
      for (final status in <EnforcementStatus>[
        EnforcementStatus.active,
        EnforcementStatus.notOpened,
        EnforcementStatus.closed,
      ]) {
        expect(
          opened.withRegion(null).withStatus(status).validate(today: today),
          <EnforcementField, IntakeError>{
            EnforcementField.region: IntakeError.regionMissing,
          },
        );
      }
      expect(opened.validate(today: today), isEmpty);
    });

    test('сайт управления — по коду региона; без региона — нет (D67)', () {
      expect(opened.regionSite, Uri.https('r77.fssp.gov.ru'));
      expect(opened.withRegion(null).regionSite, isNull);
      expect(opened.withRegion('00').regionSite, isNull);
    });
  });

  group('период долга', () {
    test('«по сегодня» стирает «по», выключение оставляет «по» пустым', () {
      final on = opened
          .withText(EnforcementField.debtPeriodTo, '01.01.2024')
          .withPeriodToToday(isToToday: true);

      expect(on.debtPeriodTo, isEmpty);
      expect(on.isDebtPeriodToToday, isTrue);
      expect(on.withPeriodToToday(isToToday: false).debtPeriodTo, isEmpty);
    });

    test('«с — по сегодня» — в черновик без «по»', () {
      final draft = opened
          .withText(EnforcementField.debtPeriodFrom, '01.01.2023')
          .withPeriodToToday(isToToday: true)
          .toDraft();

      expect(draft.debtPeriod, Period(from: DateTime(2023)));
    });

    test('пустой период — без ошибок', () {
      expect(opened.validate(today: today), isEmpty);
    });

    test('«по» без «с» — ошибка у «с»', () {
      final form = opened.withText(EnforcementField.debtPeriodTo, '01.01.2024');

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.debtPeriodFrom: IntakeError.periodFromMissing,
      });
      expect(
        opened.withPeriodToToday(isToToday: true).validate(today: today),
        <EnforcementField, IntakeError>{
          EnforcementField.debtPeriodFrom: IntakeError.periodFromMissing,
        },
      );
    });

    test('«с» без «по» и без «по сегодня» — ошибка у «по»', () {
      final form = opened.withText(
        EnforcementField.debtPeriodFrom,
        '01.01.2023',
      );

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.debtPeriodTo: IntakeError.periodToMissing,
      });
    });

    test('«по» раньше «с» — ошибка у «по»', () {
      final form = opened
          .withText(EnforcementField.debtPeriodFrom, '01.01.2024')
          .withText(EnforcementField.debtPeriodTo, '01.01.2023');

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.debtPeriodTo: IntakeError.periodOrder,
      });
    });

    test('даты периода — формат и «не позже сегодняшней»', () {
      final form = opened
          .withText(EnforcementField.debtPeriodFrom, '31.02.2023')
          .withText(EnforcementField.debtPeriodTo, '01.01.2027');

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.debtPeriodFrom: IntakeError.dateInvalid,
        EnforcementField.debtPeriodTo: IntakeError.dateInFuture,
      });
    });
  });

  group('постановление о расчёте', () {
    test('«да» — дата постановления, «нет» и «не знаю» — «запрашивали»', () {
      final yes = opened.withCalcOrder(YesNoUnknown.yes);
      final no = opened.withCalcOrder(YesNoUnknown.no);
      final unknown = opened.withCalcOrder(YesNoUnknown.unknown);

      expect((yes.showsCalcDate, yes.showsCalcRequested), (true, false));
      expect((no.showsCalcDate, no.showsCalcRequested), (false, true));
      expect(
        (unknown.showsCalcDate, unknown.showsCalcRequested),
        (false, true),
      );
      expect((opened.showsCalcDate, opened.showsCalcRequested), (false, false));
    });

    test('смена ответа стирает скрытую ветку', () {
      final dated = opened
          .withCalcOrder(YesNoUnknown.yes)
          .withText(EnforcementField.calcDate, '15.07.2024');
      final requested = opened
          .withCalcOrder(YesNoUnknown.no)
          .withCalcRequested(YesNoUnknown.yes);

      expect(dated.withCalcOrder(YesNoUnknown.no).calcDate, isEmpty);
      expect(requested.withCalcOrder(YesNoUnknown.yes).calcRequested, isNull);
      // Туда и обратно — скрытое не возвращается.
      expect(
        dated
            .withCalcOrder(YesNoUnknown.no)
            .withCalcOrder(YesNoUnknown.yes)
            .calcDate,
        isEmpty,
      );
    });

    test('«нет» ↔ «не знаю» — ответ «запрашивали» остаётся', () {
      final form = opened
          .withCalcOrder(YesNoUnknown.no)
          .withCalcRequested(YesNoUnknown.yes)
          .withCalcOrder(YesNoUnknown.unknown);

      expect(form.calcRequested, YesNoUnknown.yes);
    });

    test('дата постановления проверяется, только когда видна', () {
      final form = opened
          .withCalcOrder(YesNoUnknown.yes)
          .withText(EnforcementField.calcDate, '31.02.2024');

      expect(form.validate(today: today), <EnforcementField, IntakeError>{
        EnforcementField.calcDate: IntakeError.dateInvalid,
      });
    });

    test('черновик: «да» с датой', () {
      final draft = opened
          .withCalcOrder(YesNoUnknown.yes)
          .withText(EnforcementField.calcDate, '15.07.2024')
          .toDraft();

      expect(draft.calcDate, DateTime(2024, 7, 15));
      expect(draft.calcRequested, isNull);
    });
  });
}
