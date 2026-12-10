import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:submissions/domain/entities/submission_item.dart';
import 'package:submissions/domain/my_submissions_builder.dart';
import 'package:submissions/presentation/submission_card_mapper.dart';
import 'package:submissions/presentation/submission_card_view.dart';

import '../support/submissions_fixture.dart';

void main() {
  late SubmissionCardMapper mapper;

  setUpAll(() async {
    await AppDateFormat.ensureInitialized();
    mapper = SubmissionCardMapper(
      lookupAppLocalizations(const Locale('ru')),
      const Locale('ru'),
    );
  });

  final data = MySubmissionsBuilder.build(
    caseEntity: SubmissionsFixture.caseEntity(),
    catalog: SubmissionsFixture.catalog,
    plan: SubmissionsFixture.plan,
  );

  SubmissionCardView view(int n) =>
      mapper.map(data.itemOf(SubmissionsFixture.id(n))!);

  test('waiting — ЖДЁМ, рабочие дни, ответ до', () {
    expect(
      view(1),
      const SubmissionCardView(
        title: 'Заявление о ходе производства',
        subtitle: 'Подано лично 18.09.2026',
        status: SubmissionStatusView('Ждём', SubmissionStatusKind.wait),
        progress: 14 / 16,
        metaStart: '14 из 16 рабочих дней',
        metaEnd: 'ответ до 12 октября',
      ),
    );
  });

  group('ждём без срока — прокуратура и ведомства (SPEC AG-0054 §4)', () {
    SubmissionCardView viewOf((Submission, SubmissionTrack) pair) {
      final (submission, _) = pair;
      final data = MySubmissionsBuilder.build(
        caseEntity: SubmissionsFixture.caseEntity([pair]),
        catalog: SubmissionsFixture.catalog,
        plan: SubmissionsFixture.plan,
      );

      return mapper.map(data.itemOf(submission.id!)!);
    }

    test('ЖДЁМ без полосы и меты, «Срок ответа — {response_term}»', () {
      expect(
        viewOf(SubmissionsFixture.prosecutor),
        const SubmissionCardView(
          title: 'Жалоба в прокуратуру',
          subtitle: 'Почтой 26.09.2026',
          status: SubmissionStatusView('Ждём', SubmissionStatusKind.wait),
          note: 'Срок ответа — до 30 дней',
        ),
      );
    });

    test('нет response_term в каталоге — без подписи', () {
      final (_, track) = SubmissionsFixture.prosecutor;
      final card = viewOf((
        SubmissionsFixture.submission(
          13,
          'req_search_overview',
          DateTime(2026, 9, 26),
        ),
        track,
      ));

      expect(card.note, isNull);
      expect(card.progress, isNull);
    });
  });

  test('check — ПРОВЕРКА, сутки выделены, подпись про продление', () {
    final card = view(2);

    expect(
      card.status,
      const SubmissionStatusView('Проверка', SubmissionStatusKind.wait),
    );
    expect(card.metaStart, '4 из 10 суток');
    expect(card.metaEnd, 'решение до 15 октября');
    expect(card.isMetaStartStrong, isTrue);
    expect(
      card.note,
      'Обычно 3 суток. Могут продлить до 10, прокурор — до 30.',
    );
  });

  test('overdue — граница error, «Открыть жалобу», «Ответ пришёл»', () {
    final card = view(3);

    expect(card.status?.kind, SubmissionStatusKind.error);
    expect(card.status?.label, 'Срок вышел');
    expect(card.progress, 1);
    expect(card.metaEnd, 'ответ был нужен до 11 сентября');
    expect(card.isMetaEndError, isTrue);
    expect(card.hasErrorBorder, isTrue);
    expect(
      card.exitText,
      'Ответа нет в срок — основание для жалобы начальнику ОСП.',
    );
    expect(card.exitAction, SubmissionExitAction.openComplaint);
    expect(card.link, SubmissionCardLink.responseArrived);
  });

  test('overdue в сутках (157 УК) — решение и жалоба прокурору', () {
    final item = SubmissionItem(
      submission: SubmissionsFixture.check.$1,
      track: SubmissionsFixture.track(
        2,
        SubmissionTrackState.overdue,
        kind: TrackDeadlineKind.calendarDays,
        total: 10,
        elapsed: 10,
        dueAt: DateTime(2026, 9, 30),
      ),
    );

    final card = mapper.map(item);

    expect(card.metaEnd, 'решение было нужно до 30 сентября');
    expect(
      card.exitText,
      'Постановления нет в срок — основание для жалобы прокурору.',
    );
    expect(card.exitAction, SubmissionExitAction.none);
  });

  test('in_transit — В ПУТИ, «Добавить дату вручения»', () {
    expect(
      view(4),
      const SubmissionCardView(
        title: 'Ходатайство об аресте счетов',
        subtitle: 'Почтой · отправлено 06.10.2026',
        status: SubmissionStatusView('В пути', SubmissionStatusKind.neutral),
        note: 'Вручения ещё не было — срок не идёт.',
        link: SubmissionCardLink.addDelivery,
      ),
    );
  });

  test('appeal определение — ОПРЕДЕЛЕНИЕ, жалоба в суд, без «в план»', () {
    final card = view(5);

    expect(card.subtitle, 'Подано лично 22.09.2026 · определение 06.10.2026');
    expect(card.status?.label, 'Определение');
    expect(card.metaStart, '3 из 10 суток');
    expect(card.metaEnd, 'жалобу в суд — до 16 октября');
    expect(
      card.exitText,
      'Жалоба в районный суд. Срок в сутках, выходные считаются.',
    );
    expect(card.exitAction, SubmissionExitAction.open);
  });

  test('appeal отказ в плане — «Жалоба на отказ…» и «Документ добавлен»', () {
    final item = SubmissionItem(
      submission: SubmissionsFixture.expired.$1,
      track: SubmissionsFixture.track(
        7,
        SubmissionTrackState.appeal,
        from: TrackDeadlineFrom.refusal,
        total: 10,
        elapsed: 5,
        dueAt: DateTime(2026, 10, 16),
        exit: SubmissionsFixture.complaint,
        exitInPlan: true,
      ),
    );

    final card = mapper.map(item);

    expect(card.status?.label, 'Отказ');
    expect(card.metaEnd, 'жалобу — до 16 октября');
    expect(
      card.exitText,
      'Жалоба на отказ — в течение 10 рабочих дней. Документ добавлен в план.',
    );
  });

  test('closed отписка в плане — ОТПИСКА и «Документ добавлен в план.»', () {
    final card = view(6);

    expect(card.status?.label, 'Отписка');
    expect(card.subtitle, 'Подано лично 01.09.2026 · ответ 15.09.2026');
    expect(
      card.exitText,
      'Отписка — основание для жалобы начальнику ОСП. Документ добавлен в план.',
    );
    expect(card.exitAction, SubmissionExitAction.open);
    expect(card.note, isNull);
  });

  test('closed с истёкшим сроком жалобы — подпись, выход не в плане', () {
    final card = view(7);

    expect(card.subtitle, 'Почтой 10.08.2026 · отказ 01.09.2026');
    expect(card.note, 'Срок жалобы истёк 15 сентября');
    expect(card.exitText, 'Жалоба на отказ — в течение 10 рабочих дней.');
  });

  test('closed: немотивированный и отказ по 157 УК', () {
    final unmotivated = mapper.map(
      SubmissionItem(
        submission: Submission(
          id: 'x',
          templateId: 'req_koap_5_35_1',
          submittedAt: DateTime(2026, 9),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.refusal,
          responseAt: DateTime(2026, 9, 25),
          refusalKind: RefusalKind.unmotivated,
        ),
        track: SubmissionsFixture.track(
          1,
          SubmissionTrackState.closed,
          exit: 'complaint_fssp_koap',
          exitInPlan: true,
        ),
        document: SubmissionsFixture.catalog['req_koap_5_35_1'],
      ),
    );
    final uk157 = mapper.map(
      SubmissionItem(
        submission: Submission(
          id: 'y',
          templateId: 'req_uk_157',
          submittedAt: DateTime(2026, 8),
          channel: SubmissionChannel.inPerson,
          response: SubmissionResponse.refusal,
          responseAt: DateTime(2026, 8, 12),
        ),
        track: SubmissionsFixture.track(
          1,
          SubmissionTrackState.closed,
          kind: TrackDeadlineKind.none,
          from: null,
          exit: 'complaint_prosecutor',
          exitInPlan: true,
        ),
        document: SubmissionsFixture.catalog['req_uk_157'],
      ),
    );

    // Постановление в рамках ФЗ-229 — путь 1 К-26, районный суд (D75).
    expect(
      unmotivated.exitText,
      'Жалоба в районный суд. Срок в сутках, выходные считаются. Документ '
      'добавлен в план.',
    );
    expect(
      uk157.subtitle,
      'Подано лично 01.08.2026 · постановление 12.08.2026',
    );
    expect(uk157.status?.label, 'Отказ');
    expect(
      uk157.exitText,
      'Обжаловать можно в любое время — прокурору или в суд. Документ '
      'добавлен в план.',
    );
  });

  test('справка и уведомление — как отписка, со своими подписями (D67)', () {
    expect(
      view(8).status,
      const SubmissionStatusView('Справка', SubmissionStatusKind.error),
    );
    expect(view(8).subtitle, 'Подано лично 05.08.2026 · справка 25.08.2026');
    expect(view(8).exitText, 'Справка — основание для жалобы начальнику ОСП.');
    expect(view(8).exitAction, SubmissionExitAction.open);
    expect(
      view(12).status,
      const SubmissionStatusView('Уведомление', SubmissionStatusKind.error),
    );
    expect(
      view(12).subtitle,
      'Подано лично 02.09.2026 · уведомление 20.09.2026',
    );
    expect(
      view(12).exitText,
      'Уведомление — основание для жалобы начальнику ОСП.',
    );
  });

  test('fulfilled, sent', () {
    expect(
      view(9).status,
      const SubmissionStatusView('Выполнено', SubmissionStatusKind.success),
    );
    expect(view(10).status?.label, 'Направлено');
    expect(view(10).note, 'Сроки не отслеживаем — просто направляем.');
  });

  test('unknown и подача без трека — без статуса', () {
    expect(view(11).status, isNull);
    expect(view(11).link, SubmissionCardLink.none);
    expect(
      mapper
          .map(
            SubmissionItem(
              submission: Submission(
                templateId: 'gone_doc',
                submittedAt: DateTime(2026, 9),
                channel: SubmissionChannel.inPerson,
              ),
            ),
          )
          .title,
      'gone_doc — документа нет в каталоге',
    );
  });

  group('завершённое дело — только чтение (AG-0031, Д-111)', () {
    SubmissionCardView readOnly(int n) =>
        mapper.map(data.itemOf(SubmissionsFixture.id(n))!, isReadOnly: true);

    test('у подачи со сроком — «срок не идёт», прогресс как пришёл', () {
      final waiting = readOnly(1);

      expect(waiting.metaEnd, 'срок не идёт');
      expect(waiting.progress, view(1).progress);
      expect(waiting.metaStart, view(1).metaStart);
    });

    test(
      'ждём без срока — без «Срок ответа»: ответа больше не ждём (ревью)',
      () {
        final (submission, _) = SubmissionsFixture.prosecutor;
        final withProsecutor = MySubmissionsBuilder.build(
          caseEntity: SubmissionsFixture.caseEntity([
            SubmissionsFixture.prosecutor,
            SubmissionsFixture.check,
          ]),
          catalog: SubmissionsFixture.catalog,
          plan: SubmissionsFixture.plan,
        );
        final prosecutor = mapper.map(
          withProsecutor.itemOf(submission.id!)!,
          isReadOnly: true,
        );
        final check = mapper.map(
          withProsecutor.itemOf(SubmissionsFixture.id(2))!,
          isReadOnly: true,
        );

        expect(prosecutor.note, isNull);
        expect(prosecutor.status?.label, 'Ждём');
        // Подпись «Проверки» 157 УК — не срок ответа, остаётся.
        expect(check.note, isNotNull);
      },
    );

    test('без ссылок, выхода и жалобы', () {
      for (final item in data.all) {
        final card = mapper.map(item, isReadOnly: true);

        expect(card.link, SubmissionCardLink.none);
        expect(card.exitAction, SubmissionExitAction.none);
        expect(card.exitText, isNull);
        expect(card.isMetaEndError, isFalse);
      }
    });
  });
}
