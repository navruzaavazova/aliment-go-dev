import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

import '../../support/catalog_fixture.dart';
import '../../support/plan_form_fixture.dart';

void main() {
  final today = DateTime(2026, 9, 20);

  /// Новая подача [CatalogFixture.calc] — «Лично», «Ответа пока нет».
  SubmissionForm fresh() => SubmissionForm.fromArgs(
    SubmissionFormArgs.create(CatalogFixture.calc),
    today: today,
  );

  SubmissionForm post({
    String sent = '14.08.2024',
    String delivered = '19.08.2024',
  }) => fresh()
      .withChannel(SubmissionChannel.post)
      .withText(SubmissionField.submittedAt, sent)
      .withText(SubmissionField.deliveredAt, delivered);

  const formalReply = (
    response: SubmissionResponse.formalReply,
    refusalKind: null,
  );

  group('новая подача', () {
    test('«Лично» и «Ответа пока нет», даты ответа нет', () {
      final form = fresh();

      expect(form.channel, SubmissionChannel.inPerson);
      expect(form.response, SubmissionResponse.none);
      expect(form.showsResponseAt, isFalse);
    });

    test('ответы без «Ответили по существу» — в порядке SPEC §4', () {
      expect(fresh().answers.map((answer) => answer.response), [
        SubmissionResponse.none,
        SubmissionResponse.formalReply,
        SubmissionResponse.refusal,
        SubmissionResponse.fulfilled,
      ]);
    });

    test('5.35.1 КоАП — вместо «Отказ» два вида отказа', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.create(CatalogFixture.koap),
        today: today,
      );

      expect(form.isRefusalSplit, isTrue);
      expect(form.answers.map((answer) => answer.refusalKind), [
        null,
        null,
        RefusalKind.unmotivated,
        RefusalKind.motivated,
        null,
      ]);
    });
  });

  group('validate (SPEC §5)', () {
    test('лично — одна дата, пустая: «без даты не посчитать»', () {
      expect(fresh().validate(today: today), {
        SubmissionField.submittedAt: IntakeError.submittedAtMissing,
      });
    });

    test('почтой — дата отправки обязательна, вручения может не быть', () {
      final form = fresh().withChannel(SubmissionChannel.post);

      expect(form.validate(today: today), {
        SubmissionField.submittedAt: IntakeError.submittedAtMissing,
      });
    });

    test('почтой без вручения — в пути: delivered_at null (D63)', () {
      final form = post(delivered: '');

      expect(form.validate(today: today), isEmpty);
      expect(form.toSubmission().deliveredAt, isNull);
      expect(form.deliveredOn, isNull);
    });

    test('почтой: вручение недописано — ошибка формата', () {
      expect(post(delivered: '19.08').validate(today: today), {
        SubmissionField.deliveredAt: IntakeError.dateInvalid,
      });
    });

    test('в пути: ответ не раньше отправки', () {
      final form = post(delivered: '')
          .withAnswer(formalReply)
          .withText(SubmissionField.responseAt, '10.08.2024');

      expect(form.validate(today: today), {
        SubmissionField.responseAt: IntakeError.responseBeforeDelivered,
      });
    });

    test('вручение раньше отправки', () {
      expect(post(delivered: '10.08.2024').validate(today: today), {
        SubmissionField.deliveredAt: IntakeError.deliveredBeforeSent,
      });
    });

    test('ответ раньше вручения; лично — раньше подачи', () {
      final byPost = post()
          .withAnswer(formalReply)
          .withText(SubmissionField.responseAt, '18.08.2024');
      final inPerson = fresh()
          .withText(SubmissionField.submittedAt, '01.06.2024')
          .withAnswer(formalReply)
          .withText(SubmissionField.responseAt, '31.05.2024');

      expect(byPost.validate(today: today), {
        SubmissionField.responseAt: IntakeError.responseBeforeDelivered,
      });
      expect(inPerson.validate(today: today), {
        SubmissionField.responseAt: IntakeError.responseBeforeDelivered,
      });
    });

    test('ответ в день вручения — можно', () {
      final form = post()
          .withAnswer(formalReply)
          .withText(SubmissionField.responseAt, '19.08.2024');

      expect(form.validate(today: today), isEmpty);
    });

    test('дата позже сегодняшней и несуществующая дата', () {
      final form = post(sent: '21.09.2026', delivered: '31.02.2024');

      expect(form.validate(today: today), {
        SubmissionField.submittedAt: IntakeError.dateInFuture,
        SubmissionField.deliveredAt: IntakeError.dateInvalid,
      });
    });

    test('ответ выбран, «Дата ответа» пустая', () {
      final form = fresh()
          .withText(SubmissionField.submittedAt, '01.06.2024')
          .withAnswer(formalReply);

      expect(form.validate(today: today), {
        SubmissionField.responseAt: IntakeError.responseAtMissing,
      });
    });

    test('«Ответа пока нет» — дату ответа не проверяем, даже введённую', () {
      final form = fresh()
          .withText(SubmissionField.submittedAt, '01.06.2024')
          .withText(SubmissionField.responseAt, '31.02.2024');

      expect(form.validate(today: today), isEmpty);
    });

    test('лично — дата вручения не проверяется, даже введённая', () {
      final form = post(delivered: '01.01.2000')
          .withChannel(SubmissionChannel.inPerson);

      expect(form.validate(today: today), isEmpty);
    });
  });

  group('смена документа', () {
    final refusal = fresh()
        .withText(SubmissionField.submittedAt, '01.06.2024')
        .withAnswer((response: SubmissionResponse.refusal, refusalKind: null));

    test('обычный → КоАП: «Отказ» снят, ошибка «выберите вид отказа»', () {
      final form = refusal.withDocument(CatalogFixture.koap);

      expect(form.response, isNull);
      expect(form.templateId, CatalogFixture.koap.id);
      expect(form.submittedAt, '01.06.2024');
      expect(form.validate(today: today), {
        SubmissionField.response: IntakeError.refusalKindMissing,
      });
    });

    test('КоАП → обычный: вид отказа стёрт, «Отказ» остался', () {
      final form = refusal
          .withDocument(CatalogFixture.koap)
          .withAnswer((
            response: SubmissionResponse.refusal,
            refusalKind: RefusalKind.motivated,
          ))
          .withDocument(CatalogFixture.complaint);

      expect(form.answer, (
        response: SubmissionResponse.refusal,
        refusalKind: null,
      ));
    });
  });

  group('toSubmission', () {
    test('лично: delivered_at = submitted_at, ответа нет — без даты', () {
      final submission = fresh()
          .withText(SubmissionField.submittedAt, '01.06.2024')
          .withText(SubmissionField.responseAt, '05.06.2024')
          .toSubmission();

      expect(
        submission,
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2024, 6),
          deliveredAt: DateTime(2024, 6),
          channel: SubmissionChannel.inPerson,
        ),
      );
    });

    test('почтой, мотивированное определение по 157 УК', () {
      final submission =
          SubmissionForm.fromArgs(
                SubmissionFormArgs.create(CatalogFixture.uk),
                today: today,
              )
              .withChannel(SubmissionChannel.post)
              .withText(SubmissionField.submittedAt, '14.08.2024')
              .withText(SubmissionField.deliveredAt, '19.08.2024')
              .withAnswer((
                response: SubmissionResponse.refusal,
                refusalKind: RefusalKind.motivated,
              ))
              .withText(SubmissionField.responseAt, '02.09.2024')
              .toSubmission();

      expect(submission.channel, SubmissionChannel.post);
      expect(submission.deliveredAt, DateTime(2024, 8, 19));
      expect(submission.response, SubmissionResponse.refusal);
      expect(submission.refusalKind, RefusalKind.motivated);
      expect(submission.responseAt, DateTime(2024, 9, 2));
    });
  });

  group('реквизиты ответа (AG-0026, D65)', () {
    const refusal = (response: SubmissionResponse.refusal, refusalKind: null);
    const fulfilled = (
      response: SubmissionResponse.fulfilled,
      refusalKind: null,
    );

    SubmissionForm refused() => fresh()
        .withText(SubmissionField.submittedAt, '01.09.2026')
        .withAnswer(refusal)
        .withText(SubmissionField.responseAt, '10.09.2026')
        .withDocKind(ResponseDocKind.ruling)
        .withText(SubmissionField.responseNumber, ' 77001/26/558812 ')
        .withEssence(ResponseEssence.other)
        .withText(SubmissionField.responseEssenceText, 'Выход запланирован');

    test('видимость: идентификатор почтой; вид и суть — отписка и отказ', () {
      final none = fresh();
      final postNone = none.withChannel(SubmissionChannel.post);
      final formal = none.withAnswer(formalReply);
      final done = none.withAnswer(fulfilled);

      expect(none.showsTrackingNumber, isFalse);
      expect(postNone.showsTrackingNumber, isTrue);
      expect(none.showsDocKindAndEssence, isFalse);
      expect(none.showsResponseNumber, isFalse);
      expect(formal.showsDocKindAndEssence, isTrue);
      expect(formal.showsResponseNumber, isTrue);
      expect(refused().showsDocKindAndEssence, isTrue);
      expect(done.showsDocKindAndEssence, isFalse);
      expect(done.showsResponseNumber, isTrue);
    });

    test('текст сути — только при «Иное»', () {
      final other = refused();

      expect(other.showsResponseEssenceText, isTrue);
      expect(
        other
            .withEssence(ResponseEssence.refuseSearch)
            .showsResponseEssenceText,
        isFalse,
      );
      expect(other.withEssence(null).showsResponseEssenceText, isFalse);
      expect(
        fresh().withEssence(ResponseEssence.other).showsResponseEssenceText,
        isFalse,
      );
    });

    test('порядок видов и сути — список клиента, «Иное» последним', () {
      expect(SubmissionForm.docKinds, [
        ResponseDocKind.ruling,
        ResponseDocKind.certificate,
        ResponseDocKind.notice,
        ResponseDocKind.other,
      ]);
      expect(SubmissionForm.essences, hasLength(8));
      expect(SubmissionForm.essences.last, ResponseEssence.other);
      expect(SubmissionForm.essences, isNot(contains(ResponseEssence.unknown)));
    });

    test(
      'toSubmission: отказ с видом, номером (обрезан) и «Иное» с текстом',
      () {
        final submission = refused().toSubmission();

        expect(submission.trackingNumber, isNull);
        expect(submission.responseDocKind, ResponseDocKind.ruling);
        expect(submission.responseNumber, '77001/26/558812');
        expect(submission.responseEssence, ResponseEssence.other);
        expect(submission.responseEssenceText, 'Выход запланирован');
      },
    );

    test('«Ответа пока нет» — вид, номер, суть и текст уходят null', () {
      final submission = refused().withAnswer((
        response: SubmissionResponse.none,
        refusalKind: null,
      )).toSubmission();

      expect(submission.responseDocKind, isNull);
      expect(submission.responseNumber, isNull);
      expect(submission.responseEssence, isNull);
      expect(submission.responseEssenceText, isNull);
    });

    test('«выполнено» — номер остаётся, вид, суть и текст null', () {
      final submission = refused().withAnswer(fulfilled).toSubmission();

      expect(submission.responseNumber, '77001/26/558812');
      expect(submission.responseDocKind, isNull);
      expect(submission.responseEssence, isNull);
      expect(submission.responseEssenceText, isNull);
    });

    test('суть не «Иное» — текст null, в форме не стёрт', () {
      final form = refused().withEssence(ResponseEssence.refuseDebtCalc);
      final submission = form.toSubmission();

      expect(submission.responseEssence, ResponseEssence.refuseDebtCalc);
      expect(submission.responseEssenceText, isNull);
      expect(form.responseEssenceText, 'Выход запланирован');
    });

    test('пустые строки — null, «Иное» без текста допустимо', () {
      final submission = refused()
          .withText(SubmissionField.responseNumber, '  ')
          .withText(SubmissionField.responseEssenceText, '')
          .toSubmission();

      expect(submission.responseNumber, isNull);
      expect(submission.responseEssence, ResponseEssence.other);
      expect(submission.responseEssenceText, isNull);
      expect(refused().validate(today: today), isEmpty);
    });

    test('идентификатор: почтой 14 цифр — ок, иначе «Нужно 14 цифр»', () {
      final valid = post().withText(
        SubmissionField.trackingNumber,
        '80084512345678',
      );
      final short = post().withText(SubmissionField.trackingNumber, '8008');
      final empty = post().withText(SubmissionField.trackingNumber, '  ');

      expect(valid.validate(today: today), isEmpty);
      expect(valid.toSubmission().trackingNumber, '80084512345678');
      expect(short.validate(today: today), {
        SubmissionField.trackingNumber: IntakeError.trackingNumberInvalid,
      });
      expect(empty.validate(today: today), isEmpty);
      expect(empty.toSubmission().trackingNumber, isNull);
    });

    test('лично — идентификатор не проверяется и уходит null', () {
      final form = post()
          .withText(SubmissionField.trackingNumber, '8008')
          .withChannel(SubmissionChannel.inPerson);

      expect(form.validate(today: today), isEmpty);
      expect(form.toSubmission().trackingNumber, isNull);
      // Текст в форме на месте: назад «Почтой» — он вернётся.
      expect(form.trackingNumber, '8008');
    });

    test('правка: реквизиты подачи в форме, unknown → не выбрано', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(
          submission: Submission(
            templateId: CatalogFixture.calc.id,
            submittedAt: DateTime(2026, 9, 15),
            deliveredAt: DateTime(2026, 9, 19),
            channel: SubmissionChannel.post,
            trackingNumber: '80084512345678',
            response: SubmissionResponse.formalReply,
            responseAt: DateTime(2026, 10, 5),
            responseDocKind: ResponseDocKind.unknown,
            responseNumber: '12',
            responseEssence: ResponseEssence.unknown,
            responseEssenceText: 'текст',
          ),
          item: CatalogFixture.calc,
        ),
        today: today,
      );

      expect(form.trackingNumber, '80084512345678');
      expect(form.responseDocKind, isNull);
      expect(form.responseNumber, '12');
      expect(form.responseEssence, isNull);
      expect(form.responseEssenceText, 'текст');
    });

    test('старая подача без реквизитов — поля пустые', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(
          submission: Submission(
            templateId: CatalogFixture.calc.id,
            submittedAt: DateTime(2026, 9, 15),
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2026, 10, 2),
          ),
          item: CatalogFixture.calc,
        ),
        today: today,
      );

      expect(form.trackingNumber, isEmpty);
      expect(form.responseDocKind, isNull);
      expect(form.responseNumber, isEmpty);
      expect(form.responseEssence, isNull);
      expect(form.responseEssenceText, isEmpty);
    });

    test('смена документа переносит реквизиты', () {
      final form = refused().withDocument(CatalogFixture.complaint);

      expect(form.responseDocKind, ResponseDocKind.ruling);
      expect(form.responseNumber, ' 77001/26/558812 ');
      expect(form.responseEssence, ResponseEssence.other);
      expect(form.responseEssenceText, 'Выход запланирован');
    });
  });

  group('правка', () {
    test('поля подачи на месте; лично — без даты вручения в форме', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(
          submission: Submission(
            templateId: CatalogFixture.koap.id,
            submittedAt: DateTime(2024, 7, 3),
            deliveredAt: DateTime(2024, 7, 3),
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2024, 7, 17),
            refusalKind: RefusalKind.motivated,
          ),
          item: CatalogFixture.koap,
        ),
        today: today,
      );

      expect(form.submittedAt, '03.07.2024');
      expect(form.deliveredAt, isEmpty);
      expect(form.answer, (
        response: SubmissionResponse.refusal,
        refusalKind: RefusalKind.motivated,
      ));
      expect(form.responseAt, '17.07.2024');
    });

    test('«ответили по существу» — в форме ответа нет, ответ не выбран', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(
          submission: Submission(
            templateId: CatalogFixture.calc.id,
            submittedAt: DateTime(2024, 6),
            deliveredAt: DateTime(2024, 6),
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.reply,
          ),
          item: CatalogFixture.calc,
        ),
        today: today,
      );

      expect(form.response, isNull);
      expect(form.validate(today: today), {
        SubmissionField.response: IntakeError.responseMissing,
      });
    });
  });

  group('Ревью, итерация 1: правка без категории документа', () {
    final motivated = Submission(
      templateId: CatalogFixture.koap.id,
      submittedAt: DateTime(2024, 7, 3),
      deliveredAt: DateTime(2024, 7, 3),
      channel: SubmissionChannel.inPerson,
      response: SubmissionResponse.refusal,
      responseAt: DateTime(2024, 7, 17),
      refusalKind: RefusalKind.motivated,
    );
    const motivatedAnswer = (
      response: SubmissionResponse.refusal,
      refusalKind: RefusalKind.motivated,
    );

    test('документа нет в каталоге — вид отказа отмечен и сохраняется', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(submission: motivated, item: null),
        today: today,
      );

      expect(form.isRefusalSplit, isTrue);
      expect(form.answers, contains(motivatedAnswer));
      expect(form.answer, motivatedAnswer);
      expect(form.validate(today: today), isEmpty);
      expect(form.toSubmission(), motivated);
    });

    test('кэш до AG-0019: документ без category — так же', () {
      const withoutCategory = CatalogItem(
        id: 'req_koap_5_35_1',
        title: 'Заявление по 5.35.1 КоАП',
        hasTemplate: true,
      );
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(submission: motivated, item: withoutCategory),
        today: today,
      );

      expect(form.toSubmission().refusalKind, RefusalKind.motivated);
    });

    test('смена ответа не переставляет варианты', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(submission: motivated, item: null),
        today: today,
      ).withAnswer(formalReply);

      expect(form.isRefusalSplit, isTrue);
      expect(form.answers, contains(motivatedAnswer));
    });

    test('без вида отказа у подачи и без категории — отказ один', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(
          submission: Submission(
            templateId: 'req_removed',
            submittedAt: DateTime(2024, 6),
            channel: SubmissionChannel.inPerson,
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2024, 6, 20),
          ),
          item: null,
        ),
        today: today,
      );

      expect(form.isRefusalSplit, isFalse);
      expect(form.validate(today: today), isEmpty);
    });
  });
  group('из плана (AG-0022)', () {
    SubmissionForm fromPlan() =>
        SubmissionForm.fromArgs(PlanFormFixture.args(), today: today);

    test('«Лично», дата подачи — сегодня, ответа не спрашивает', () {
      final form = fromPlan();

      expect(form.channel, SubmissionChannel.inPerson);
      expect(form.submittedAt, '20.09.2026');
      expect(form.deliveredAt, isEmpty);
      expect(form.asksResponse, isFalse);
      expect(form.validate(today: today), isEmpty);
      expect(
        form.toSubmission(),
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9, 20),
          deliveredAt: DateTime(2026, 9, 20),
          channel: SubmissionChannel.inPerson,
        ),
      );
    });

    test('почтой без вручения — без ошибок, ответа нет в ошибках', () {
      final form = fromPlan().withChannel(SubmissionChannel.post);

      expect(form.validate(today: today), isEmpty);
    });

    test('дата подачи раньше дня плана — ошибка у поля (ревью)', () {
      final form = fromPlan().withText(
        SubmissionField.submittedAt,
        '14.09.2026',
      );

      expect(form.validate(today: today), {
        SubmissionField.submittedAt: IntakeError.submittedBeforePlan,
      });
    });

    test('почтой: дата отправки раньше дня плана — ошибка у неё', () {
      final form = fromPlan()
          .withChannel(SubmissionChannel.post)
          .withText(SubmissionField.submittedAt, '14.09.2026')
          .withText(SubmissionField.deliveredAt, '16.09.2026');

      expect(form.validate(today: today), {
        SubmissionField.submittedAt: IntakeError.submittedBeforePlan,
      });
    });

    test('в день плана — проходит', () {
      final form = fromPlan().withText(
        SubmissionField.submittedAt,
        '15.09.2026',
      );

      expect(form.validate(today: today), isEmpty);
    });

    test('created_at в UTC — граница по местному дню плана', () {
      final createdAt = DateTime.utc(2026, 9, 15, 22, 30);
      final planDay = PlanSubmissions.planDay(createdAt);
      final dayBefore = planDay.subtract(const Duration(days: 1));
      String text(DateTime date) => DateInput.format(date);
      final form = SubmissionForm.fromArgs(
        PlanFormFixture.args(planCreatedAt: createdAt),
        today: today,
      );

      expect(
        form
            .withText(SubmissionField.submittedAt, text(planDay))
            .validate(today: today),
        isEmpty,
      );
      expect(
        form
            .withText(SubmissionField.submittedAt, text(dayBefore))
            .validate(today: today),
        {SubmissionField.submittedAt: IntakeError.submittedBeforePlan},
      );
    });

    test('без дня плана — ограничения нет', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.fromPlan(
          item: CatalogFixture.calc,
          plan: const SubmissionPlanContext(caseId: PlanFormFixture.caseId),
        ),
        today: today,
      ).withText(SubmissionField.submittedAt, '01.01.2026');

      expect(form.validate(today: today), isEmpty);
    });

    test('дата отсчёта: лично — подача, почтой — вручение', () {
      final form = fromPlan();
      final post = form
          .withChannel(SubmissionChannel.post)
          .withText(SubmissionField.deliveredAt, '22.09.2026');

      expect(form.deliveredOn, DateTime(2026, 9, 20));
      expect(post.deliveredOn, DateTime(2026, 9, 22));
      expect(form.withChannel(SubmissionChannel.post).deliveredOn, isNull);
    });
  });

  group('id подачи (D63)', () {
    final saved = Submission(
      id: 'sub-1',
      templateId: CatalogFixture.calc.id,
      submittedAt: DateTime(2024, 6),
      channel: SubmissionChannel.inPerson,
      deliveredAt: DateTime(2024, 6),
    );

    test('правка сохраняет id подачи', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.edit(submission: saved, item: CatalogFixture.calc),
        today: today,
      );

      expect(form.id, 'sub-1');
      expect(form.toSubmission().id, 'sub-1');
      expect(form.withDocument(CatalogFixture.koap).id, 'sub-1');
    });

    test('новая подача — без id', () {
      final form = fresh().withText(SubmissionField.submittedAt, '01.06.2024');

      expect(form.toSubmission().id, isNull);
    });

    test('правка из «Мои подачи» — блок ответа есть, дня плана нет', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.editInCase(
          caseId: 'case-1',
          submission: saved,
          item: CatalogFixture.calc,
        ),
        today: today,
      );

      expect(form.asksResponse, isTrue);
      expect(form.notBefore, isNull);
      expect(form.id, 'sub-1');
    });

    test('новая из «Мои подачи» — как из анкеты, без правила дня плана', () {
      final form = SubmissionForm.fromArgs(
        SubmissionFormArgs.fromCase(item: CatalogFixture.calc, caseId: 'c'),
        today: today,
      );

      expect(form.asksResponse, isTrue);
      expect(form.notBefore, isNull);
      expect(form.submittedAt, isEmpty);
    });
  });
}
