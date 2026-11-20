import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  group('S8 — план с документами', () {
    setUp(
      () => harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments())),
    );

    testWidgets('шапка: алгоритм, «{должник} · план от {дата}»', (
      tester,
    ) async {
      await harness.pump(tester);

      expect(find.text('Пристав бездействует'), findsOneWidget);
      expect(find.text('Иванов И. И. · план от 19 сентября'), findsOneWidget);
    });

    testWidgets(
      'слои: резюме, предупреждения, допущения, шаги, подсказка (D73)',
      (tester) async {
        await harness.pump(tester, surfaceSize: const Size(402, 2400));

        double top(Finder finder) => tester.getTopLeft(finder).dy;
        final summary = find.byType(SummaryCard);
        final warnings = find.text('ПРЕДУПРЕЖДЕНИЯ');
        final assumptions = find.text('ДОПУЩЕНИЯ');
        final steps = find.text('ШАГИ · 3');
        final hint = find.textContaining('Ходатайства отправляйте почтой');

        expect(top(summary), lessThan(top(warnings)));
        expect(top(warnings), lessThan(top(assumptions)));
        expect(top(assumptions), lessThan(top(steps)));
        expect(top(steps), lessThan(top(hint)));
        // Групп СЕЙЧАС · ПОТОМ · ЕСЛИ нет: шаги «Шаг 1…N» подряд.
        expect(find.textContaining('СЕЙЧАС'), findsNothing);
        expect(
          tester
              .widgetList<StepCard>(find.byType(StepCard))
              .map((card) => card.number),
          [1, 2, 3],
        );
      },
    );

    testWidgets('ветка: плашка условия и «Пришёл ответ» → S9 документа', (
      tester,
    ) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2400));

      final branch = tester.widgetList<StepCard>(find.byType(StepCard)).last;
      expect(branch.condition, 'Пришла отписка или срок истёк');

      await tester.tap(find.text('Пришёл ответ'));
      await tester.pump();

      expect(harness.router.documents, ['req_ip_status_info']);
      expect(harness.router.editedSubmissions, isEmpty);
    });

    testWidgets(
      '«Пришёл ответ» при подаче — её правка, сохранили — перечитать',
      (tester) async {
        final sent = Submission(
          id: 'sub-1',
          templateId: 'req_ip_status_info',
          submittedAt: DateTime(2026, 9, 21),
          channel: SubmissionChannel.post,
        );
        harness
          ..whenOutcome(
            PlanHarness.ready(
              PlanFixture.withDocuments(),
              facts: Facts(submissions: [sent]),
            ),
          )
          ..router.submissionEdited = true;
        await harness.pump(tester, surfaceSize: const Size(402, 2400));
        clearInteractions(harness.loadPlan);

        await tester.tap(find.text('Пришёл ответ'));
        await tester.pumpAndSettle();

        expect(harness.router.editedSubmissions, [sent]);
        verify(() => harness.loadPlan(any())).called(1);
      },
    );

    group('смена статуса (AG-0048, D84)', () {
      testWidgets(
        '«Изменить статус…» вместо «Пришёл ответ»: диалог, «Сменить» — анкета дела, вернулись — перечитать',
        (tester) async {
          harness.whenOutcome(
            PlanHarness.ready(
              PlanFixture.closedLost(),
              facts: PlanFixture.closedFacts,
            ),
          );
          await harness.pump(tester, surfaceSize: const Size(402, 2400));
          clearInteractions(harness.loadPlan);

          final card = tester.widgetList<StepCard>(find.byType(StepCard)).last;
          expect(card.actionLabel, 'Изменить статус на «Не возбуждено»');
          expect(card.actionIcon, AlgIcons.swapHoriz);
          expect(find.text('Пришёл ответ'), findsNothing);

          await tester.tap(find.text('Изменить статус на «Не возбуждено»'));
          await tester.pumpAndSettle();

          expect(harness.router.statusChangeAsked, 1);
          expect(harness.router.caseIntakes, [
            (PlanFixture.caseTitle, EnforcementStatus.notOpened),
          ]);
          verify(() => harness.loadPlan(any())).called(1);
        },
      );

      testWidgets('«Отмена» — анкеты нет, план не перечитывается', (
        tester,
      ) async {
        harness
          ..whenOutcome(
            PlanHarness.ready(
              PlanFixture.closedLost(),
              facts: PlanFixture.closedFacts,
            ),
          )
          ..router.statusChangeAnswer = false;
        await harness.pump(tester, surfaceSize: const Size(402, 2400));
        clearInteractions(harness.loadPlan);

        await tester.tap(find.text('Изменить статус на «Не возбуждено»'));
        await tester.pumpAndSettle();

        expect(harness.router.statusChangeAsked, 1);
        expect(harness.router.caseIntakes, isEmpty);
        verifyNever(() => harness.loadPlan(any()));
      });

      testWidgets('завершённое дело — действия нет', (tester) async {
        harness.whenOutcome(
          PlanHarness.ready(
            PlanFixture.closedLost(),
            facts: PlanFixture.closedFacts,
            archivedAt: DateTime(2026, 9, 30),
          ),
        );
        await harness.pump(tester, surfaceSize: const Size(402, 2400));

        expect(find.text('Изменить статус на «Не возбуждено»'), findsNothing);
      });
    });

    group('ответ по шагу блока — ход блока (AG-0039, П8)', () {
      Submission sent({
        SubmissionResponse response = SubmissionResponse.none,
      }) => Submission(
        id: 'sub-1',
        templateId: 'req_ip_status_info',
        submittedAt: DateTime(2026, 9, 21),
        channel: SubmissionChannel.post,
        response: response,
        responseAt: response == SubmissionResponse.none
            ? null
            : DateTime(2026, 9, 24),
      );

      PlanReady blockPlan({Submission? submission}) => PlanHarness.ready(
        PlanFixture.withBlockReply(),
        facts: Facts(submissions: [?submission]),
        bank: PlanFixture.blockBank,
        submissionsEntry: const SubmissionsEntry(
          overdueCount: 0,
          waitingCount: 1,
        ),
      );

      /// Первая загрузка — [before], перечитывание после возврата — [after].
      void whenReloaded(PlanOutcome before, PlanOutcome after) {
        var calls = 0;
        when(() => harness.loadPlan(any())).thenAnswer(
          (_) async => Result.success(calls++ == 0 ? before : after),
        );
      }

      Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
        await harness.pump(tester, surfaceSize: const Size(402, 3000));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      final answered = sent(response: SubmissionResponse.refusal);

      testWidgets('«Пришёл ответ», правка подачи с ответом — ход, не S5', (
        tester,
      ) async {
        whenReloaded(
          blockPlan(submission: sent()),
          blockPlan(submission: answered),
        );
        harness.router.submissionEdited = true;

        await tapAndSettle(tester, find.text('Пришёл ответ'));

        expect(harness.router.editedSubmissions, [sent()]);
        expect(harness.router.updatedBlocks, ['koap_5_35_1']);
        expect(harness.router.replyKeys, [
          'req_ip_status_info:refusal:'
              '${DateTime(2026, 9, 24).toUtc().toIso8601String()}:',
        ]);
        expect(harness.router.situations, isEmpty);
      });

      testWidgets('«Пришёл ответ», S9 — отметили подачу с ответом — ход', (
        tester,
      ) async {
        whenReloaded(blockPlan(), blockPlan(submission: answered));
        harness.router.documentChanged = true;

        await tapAndSettle(tester, find.text('Пришёл ответ'));

        expect(harness.router.documents, ['req_ip_status_info']);
        expect(harness.router.updatedBlocks, ['koap_5_35_1']);
      });

      testWidgets('ответ записан в «Моих подачах» — ход (ревью п. 1)', (
        tester,
      ) async {
        whenReloaded(
          blockPlan(submission: sent()),
          blockPlan(submission: answered),
        );
        harness.router.submissionsChanged = true;

        await tapAndSettle(tester, find.text('Мои подачи'));

        expect(harness.router.submissions, [PlanFixture.caseTitle]);
        expect(harness.router.updatedBlocks, ['koap_5_35_1']);
      });

      testWidgets('ответ записан на S9 из строки документа — ход', (
        tester,
      ) async {
        whenReloaded(blockPlan(), blockPlan(submission: answered));
        harness.router.documentChanged = true;

        await tapAndSettle(tester, find.text('Заявление о ходе производства'));

        expect(harness.router.documents, ['req_ip_status_info']);
        expect(harness.router.updatedBlocks, ['koap_5_35_1']);
      });

      testWidgets('сохранили без ответа — план перечитан, хода нет', (
        tester,
      ) async {
        whenReloaded(
          blockPlan(submission: sent()),
          blockPlan(submission: sent()),
        );
        harness.router.submissionEdited = true;

        await tapAndSettle(tester, find.text('Пришёл ответ'));

        verify(() => harness.loadPlan(any())).called(2);
        expect(harness.router.updatedBlocks, isEmpty);
      });
    });

    testWidgets('план устарел — плашка, «Обновить план» → S5 (D73)', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withDocuments(),
          staleSince: DateTime(2026, 9, 25, 12),
        ),
      );
      await harness.pump(tester, surfaceSize: const Size(402, 2400));

      expect(
        find.text(
          'Факты изменились 25 сентября — план собран до этого. '
          'Пересобрать займёт около 20 секунд.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Обновить план'));
      await tester.pump();

      expect(harness.router.situations, [(PlanFixture.caseTitle, null)]);
    });

    testWidgets('производство окончено — «Ситуация изменилась» без чипс S5', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withDocuments(),
          facts: const Facts(
            enforcement: Enforcement(status: EnforcementStatus.closed),
          ),
        ),
      );
      await harness.pump(tester);

      await tester.tap(find.text('Ситуация изменилась'));
      await tester.pump();

      expect(harness.router.situationStatuses, [EnforcementStatus.closed]);
    });

    testWidgets('старый план без wait и condition — без бейджей и плашек', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withDocuments(
            steps: [
              PlanFixture.step(n: 1, title: 'Первый'),
              PlanFixture.step(n: 2, title: 'Второй'),
            ],
          ),
        ),
      );
      await harness.pump(tester);

      final cards = tester.widgetList<StepCard>(find.byType(StepCard));
      expect(cards.map((card) => card.condition), [null, null]);
      expect(cards.map((card) => card.badge), [null, null]);
      expect(find.text('Пришёл ответ'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('метрики: шагов, документов, срока нет — «—»', (tester) async {
      await harness.pump(tester);

      final strip = tester.widget<MetricStrip>(find.byType(MetricStrip));
      expect(strip.items.map((i) => i.value), ['3', '4', '—']);
      expect(strip.items.map((i) => i.label), [
        'шага',
        'документа',
        'ближайший срок',
      ]);
      expect(strip.items.last.isMuted, isTrue);
    });

    testWidgets('строки документов: ready, missing, без шаблона', (
      tester,
    ) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      expect(find.byIcon(AlgIcons.checkCircle), findsNWidgets(2));
      expect(find.text('НУЖНЫ ДАННЫЕ'), findsOneWidget);
      expect(find.text('жалоба начальнику ОСП'), findsOneWidget);
      expect(
        find.text('16 раб. дней с вручения', findRichText: true),
        findsNothing,
      );
    });

    testWidgets('тап по строке — S9', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.text('Арест счетов и имущества'));
      await tester.pump();

      expect(harness.router.documents, ['pet_arrest_accounts_property']);
    });

    testWidgets('строка «шаблон готовится» — тоже S9, с шагом (D61)', (
      tester,
    ) async {
      // В условном шаге строк документов нет — шаг без условия.
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withDocuments(
            steps: [
              PlanFixture.step(
                n: 4,
                kind: StepKind.document,
                title: 'Подайте жалобу',
                documents: const ['complaint_osp_head'],
              ),
            ],
          ),
        ),
      );
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.text('Жалоба начальнику ОСП'));
      await tester.pump();

      expect(harness.router.documents, ['complaint_osp_head']);
      // Номер — как на экране: основные шаги нумеруются заново (AG-0044).
      expect(harness.router.documentSteps, [(1, 'Подайте жалобу')]);
    });

    testWidgets('S9 вернула изменения — план перечитан без скелета', (
      tester,
    ) async {
      harness.router.documentChanged = true;
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.text('Арест счетов и имущества'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(PlanSkeleton), findsNothing);
      verify(() => harness.loadPlan.forget()).called(1);
      verify(() => harness.loadPlan(any())).called(2);
    });

    testWidgets('S9 без изменений — план не перечитывается', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.text('Арест счетов и имущества'));
      await tester.pumpAndSettle();

      verifyNever(() => harness.loadPlan.forget());
      verify(() => harness.loadPlan(any())).called(1);
    });

    testWidgets('липкая панель: «Ситуация изменилась» — S5 (D58)', (
      tester,
    ) async {
      await harness.pump(tester);

      expect(find.text('Ситуация изменилась'), findsOneWidget);
      expect(find.text('Скачать все'), findsOneWidget);

      await tester.tap(find.text('Ситуация изменилась'));
      await tester.pump();

      expect(harness.router.situations, [(PlanFixture.caseTitle, null)]);
    });

    testWidgets('«Это не так» — S5 с этим допущением (D58)', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.text('Это не так'));
      await tester.pump();

      expect(harness.router.situations, [
        (
          PlanFixture.caseTitle,
          'Исходим из того, что должник не работает официально.',
        ),
      ]);
    });

    testWidgets('«Назад» — к делу', (tester) async {
      await harness.pump(tester);

      await tester.tap(find.byIcon(AlgIcons.arrowBack));
      await tester.pump();

      expect(harness.router.caseCalls, 1);
    });
  });

  group('S8 — ПОДАНО (AG-0022)', () {
    final deadline = PlanFixture.withDocuments().steps.first.deadline;

    setUp(
      () => harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withDocuments(),
          facts: Facts(
            submissions: [
              Submission(
                templateId: 'req_ip_status_info',
                submittedAt: DateTime(2026, 9, 22),
                deliveredAt: DateTime(2026, 9, 22),
                channel: SubmissionChannel.inPerson,
              ),
            ],
          ),
        ),
      ),
    );

    testWidgets('поданный — пилюля ПОДАНО вместо скачивания', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      expect(find.text('ПОДАНО'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(DocRow, 'Заявление о ходе производства'),
          matching: find.byIcon(AlgIcons.download),
        ),
        findsNothing,
      );
    });

    testWidgets('тап — S9 со сроком шага и днём плана', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.text('Заявление о ходе производства'));
      await tester.pump();

      expect(harness.router.documents, ['req_ip_status_info']);
      expect(harness.router.documentPlans, [(deadline, PlanFixture.createdAt)]);
    });
  });

  group('S8 — скачивание (AG-0017)', () {
    setUp(
      () => harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments())),
    );

    /// Sheet уезжает анимацией маршрута; скачивание к этому времени идёт.
    Future<void> closeSheet(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// Тост висит 3 с — дожидаемся его ухода, чтобы не оставить таймер.
    Future<void> dismissToast(WidgetTester tester) async {
      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();
    }

    testWidgets('download в строке — спиннер, остальные неактивны, тост', (
      tester,
    ) async {
      final pending = Completer<Result<AppFailure, DocumentDownloadOutcome>>();
      when(() => harness.downloadDocument(any()))
          .thenAnswer((_) => pending.future);
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.byIcon(AlgIcons.download).first);
      await tester.pump();

      final rows = tester
          .widgetList<DocRow>(find.byType(DocRow))
          .where((row) => row.onDownload != null || row.isDownloading);
      expect(rows.where((row) => row.isDownloading), hasLength(1));
      expect(rows.where((row) => row.onDownload != null), isEmpty);
      final downloadAll = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Скачать все'),
      );
      expect(downloadAll.isEnabled, isFalse);

      pending.complete(const Result.success(DocumentDownloadOutcome.saved));
      await tester.pump();
      await tester.pump();

      expect(find.text('Документ скачан'), findsOneWidget);
      expect(find.byType(Spinner), findsNothing);
      await dismissToast(tester);
    });

    testWidgets('бэкенд: не хватает данных — тост с «Открыть» → S9', (
      tester,
    ) async {
      when(() => harness.downloadDocument(any())).thenAnswer(
        (_) async =>
            const Result.success(DocumentDownloadOutcome.missingFields),
      );
      await harness.pump(tester, surfaceSize: const Size(402, 2000));

      await tester.tap(find.byIcon(AlgIcons.download).first);
      await tester.pump();
      await tester.pump();
      expect(find.text('Для документа не хватает данных'), findsOneWidget);

      await tester.tap(find.text('Открыть'));
      await tester.pumpAndSettle();

      expect(harness.router.documents, ['req_ip_status_info']);
    });

    testWidgets('«Скачать все» при «нужны данные» — sheet «Готово 2 из 3»', (
      tester,
    ) async {
      await harness.pump(tester);

      await tester.tap(find.text('Скачать все'));
      await tester.pumpAndSettle();

      expect(find.byType(ActionSheet), findsOneWidget);
      expect(find.text('Готово 2 из 3'), findsOneWidget);
      expect(
        find.text('1 документ не войдёт в архив: для него не хватает данных.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ActionSheet),
          matching: find.text('Арест счетов и имущества'),
        ),
        findsOneWidget,
      );
      verifyNever(() => harness.downloadPlanDocuments(any()));
    });

    testWidgets('«Скачать готовые» — loading, затем тост «Скачано …»', (
      tester,
    ) async {
      final pending = Completer<Result<AppFailure, DownloadAllOutcome>>();
      when(() => harness.downloadPlanDocuments(any()))
          .thenAnswer((_) => pending.future);
      await harness.pump(tester);

      await tester.tap(find.text('Скачать все'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Скачать готовые'));
      await closeSheet(tester);

      expect(find.byType(ActionSheet), findsNothing);
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Скачать все'))
            .isLoading,
        isTrue,
      );
      final params =
          verify(() => harness.downloadPlanDocuments(captureAny()))
                  .captured
                  .single
              as DownloadPlanDocumentsParams;
      expect(params.archiveName, 'Документы по алиментам 19.09.2026.zip');
      expect(params.documents.map((d) => d.templateId), [
        'req_ip_status_info',
        'pet_property_financial_check',
      ]);

      pending.complete(const Result.success(DownloadAllDone(2)));
      await tester.pump();
      await tester.pump();

      expect(find.text('Скачано 2 документа'), findsOneWidget);
      await dismissToast(tester);
    });

    testWidgets('«Дозаполнить» — S9 документа с «нужны данные»', (
      tester,
    ) async {
      await harness.pump(tester);

      await tester.tap(find.text('Скачать все'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Дозаполнить'));
      await tester.pumpAndSettle();

      expect(harness.router.documents, ['pet_arrest_accounts_property']);
    });

    testWidgets('часть не собралась — тост с названием и «Открыть»', (
      tester,
    ) async {
      when(() => harness.downloadPlanDocuments(any())).thenAnswer(
        (_) async => const Result.success(
          DownloadAllPartial(
            saved: 1,
            attempted: 2,
            firstFailed: PlanDocumentItem(
              templateId: 'pet_property_financial_check',
              title: 'Выявление имущества и доходов',
              status: PlanDocumentStatus.ready,
            ),
          ),
        ),
      );
      await harness.pump(tester);

      await tester.tap(find.text('Скачать все'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Скачать готовые'));
      await closeSheet(tester);

      expect(
        find.text(
          'Скачано 1 из 2. «Выявление имущества и доходов» не собрался — '
          'откройте его и повторите',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Открыть'));
      await tester.pumpAndSettle();

      expect(harness.router.documents, ['pet_property_financial_check']);
    });

    testWidgets('не собралось ничего — «Повторить» запускает снова', (
      tester,
    ) async {
      when(() => harness.downloadPlanDocuments(any()))
          .thenAnswer((_) async => const Result.success(DownloadAllFailed()));
      await harness.pump(tester);

      await tester.tap(find.text('Скачать все'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Скачать готовые'));
      await closeSheet(tester);

      expect(
        find.text(
          'Не удалось собрать документы. Проверьте интернет и повторите',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Повторить'));
      await tester.pump();
      await tester.pump();

      verify(() => harness.downloadPlanDocuments(any())).called(2);
      await dismissToast(tester);
    });
  });

  group('S8 — пустые слои и незнакомое', () {
    testWidgets('нет предупреждений и допущений — нет и заголовков', (
      tester,
    ) async {
      final plan = PlanFixture.withDocuments();
      harness.whenOutcome(
        PlanHarness.ready(
          Plan(
            id: plan.id,
            caseId: plan.caseId,
            turnId: plan.turnId,
            version: plan.version,
            createdAt: plan.createdAt,
            algorithm: plan.algorithm,
            summary: plan.summary,
            steps: plan.steps,
            documents: plan.documents,
          ),
        ),
      );

      await harness.pump(tester);

      expect(find.text('ПРЕДУПРЕЖДЕНИЯ'), findsNothing);
      expect(find.text('ДОПУЩЕНИЯ'), findsNothing);
    });

    testWidgets('незнакомый алгоритм — подзаголовок вместо названия', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(
          PlanFixture.withDocuments(algorithm: PlanAlgorithm.unknown),
        ),
      );

      await harness.pump(tester);

      expect(find.text('Пристав бездействует'), findsNothing);
      expect(find.text('Иванов И. И.'), findsOneWidget);
      expect(find.text('План от 19 сентября'), findsOneWidget);
    });
  });

  testWidgets('шаг без тела и срока — без подписи', (tester) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withDocuments(
          steps: [PlanFixture.step(n: 1, title: 'Только заголовок', body: '')],
        ),
      ),
    );

    await harness.pump(tester);

    expect(tester.widget<StepCard>(find.byType(StepCard)).caption, isNull);
  });

  group('S8-wait — план без документов', () {
    setUp(() => harness.whenOutcome(PlanHarness.ready(PlanFixture.waiting())));

    testWidgets('бейдж срока ответа и метрика «срок ответа»', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 1400));

      expect(find.text('ОТВЕТ ДО 12 ОКТЯБРЯ'), findsOneWidget);
      final strip = tester.widget<MetricStrip>(find.byType(MetricStrip));
      expect(strip.items.map((i) => i.value), ['3', '—', '12 окт.']);
      expect(strip.items[1].isMuted, isTrue);
      expect(strip.items.last.isAccent, isTrue);
      expect(strip.items.last.label, 'срок ответа');
    });

    testWidgets('шаги подряд, ветка — с плашкой условия (D73)', (tester) async {
      await harness.pump(tester, surfaceSize: const Size(402, 1400));

      expect(find.text('ШАГИ · 3'), findsOneWidget);
      expect(
        tester.widgetList<StepCard>(find.byType(StepCard)).last.condition,
        'Пришла отписка или срок истёк',
      );
    });

    testWidgets('срок прошёл — ни бейджа, ни даты: относительный срок, «—»', (
      tester,
    ) async {
      harness.whenOutcome(
        PlanHarness.ready(PlanFixture.waiting(), today: DateTime(2026, 11, 2)),
      );

      await harness.pump(tester, surfaceSize: const Size(402, 1400));

      expect(find.byType(WaitBadge), findsNothing);
      expect(find.textContaining('16 раб. дней с вручения'), findsOneWidget);
      final strip = tester.widget<MetricStrip>(find.byType(MetricStrip));
      expect(strip.items.last.value, '—');
      expect(strip.items.last.isMuted, isTrue);
    });

    testWidgets('одна кнопка и подпись «Скачивать нечего…»', (tester) async {
      await harness.pump(tester);

      expect(find.text('Скачать все'), findsNothing);
      expect(find.text('Ситуация изменилась'), findsOneWidget);
      expect(
        find.text('Скачивать нечего: документы появятся, когда придёт ответ'),
        findsOneWidget,
      );
    });

    testWidgets('«Ситуация изменилась» — S5 (D58)', (tester) async {
      await harness.pump(tester);

      await tester.tap(find.text('Ситуация изменилась'));
      await tester.pump();

      expect(harness.router.situations, [(PlanFixture.caseTitle, null)]);
    });
  });

  group('S8-stop', () {
    for (final (reason, text) in <(StopReason, String)>[
      (StopReason.abroad, 'Должник за границей — приставы не помогут.'),
      (StopReason.appealCassation, 'Нужно обжаловать решение суда'),
      (StopReason.outOfScope, 'Ситуация не подходит под алгоритмы'),
      (StopReason.unknown, 'Ситуация не подходит под алгоритмы'),
    ]) {
      testWidgets('${reason.name} — тексты по причине, без липкой панели', (
        tester,
      ) async {
        harness.whenOutcome(PlanHarness.stop(reason));

        await harness.pump(tester);

        expect(find.text('Разбор остановлен'), findsOneWidget);
        expect(find.text('Иванов И. И. · 19 сентября'), findsOneWidget);
        expect(find.textContaining(text), findsOneWidget);
        expect(find.byType(StickyActionBar), findsNothing);
        expect(find.byType(DocRow), findsWidgets);
      });
    }

    testWidgets('два выхода: юрист и «Изменить ответ» с прошлым текстом', (
      tester,
    ) async {
      harness.whenOutcome(PlanHarness.stop(StopReason.abroad));

      await harness.pump(tester);
      await tester.tap(find.text('Обратиться к юристу'));
      await tester.pumpAndSettle();

      // Тот же шит юриста, что у плашки шага (SPEC AG-0047 §5).
      expect(find.text('Написать в Telegram'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Закрыть'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Изменить ответ'));
      await tester.pump();

      expect(find.text('Написать в Telegram'), findsNothing);
      expect(harness.router.situations, [(PlanFixture.caseTitle, null)]);
    });
  });

  group('Загрузка и ошибки', () {
    testWidgets('пока грузится — скелет плана', (tester) async {
      final pending = Completer<Result<AppFailure, PlanOutcome>>();
      when(() => harness.loadPlan(any())).thenAnswer((_) => pending.future);

      await harness.pump(tester, settle: false);

      expect(find.byType(PlanSkeleton), findsOneWidget);
      pending.complete(
        Result.success(PlanHarness.ready(PlanFixture.withDocuments())),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PlanSkeleton), findsNothing);
    });

    testWidgets('нет сети — «Повторить» перезапрашивает', (tester) async {
      harness.whenFailure(const NoConnectionFailure());

      await harness.pump(tester);
      expect(find.text('Не удалось получить план'), findsOneWidget);

      harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments()));
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();

      expect(find.byType(SummaryCard), findsOneWidget);
    });

    testWidgets('404 дела — без «Повторить», только к делу', (tester) async {
      harness.whenFailure(const CaseNotFoundFailure());

      await harness.pump(tester);

      expect(find.text('Повторить'), findsNothing);
      await tester.tap(find.text('Вернуться к делу'));
      await tester.pump();
      expect(harness.router.caseCalls, 1);
    });

    testWidgets('ход без плана и стопа — сразу к делу', (tester) async {
      harness.whenOutcome(const PlanNotAvailable());

      // Роутер-регистратор никуда не ведёт — экран остаётся со скелетом.
      await harness.pump(tester, settle: false);
      await tester.pump();

      expect(harness.router.caseCalls, 1);
    });
  });

  testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
    harness.whenOutcome(PlanHarness.ready(PlanFixture.withDocuments()));

    await harness.pump(
      tester,
      surfaceSize: const Size(360, 640),
      textScale: 1.3,
    );

    expect(tester.takeException(), isNull);
  });

  group('строка «Мои подачи» (AG-0023)', () {
    PlanReady withEntry(SubmissionsEntry? entry) {
      final ready = PlanHarness.ready(PlanFixture.withDocuments());
      final data = ready.data;

      return PlanReady(
        PlanScreenData(
          algorithm: data.algorithm,
          caseTitle: data.caseTitle,
          createdAt: data.createdAt,
          summary: data.summary,
          stepCount: data.stepCount,
          documentCount: data.documentCount,
          nearestDeadline: data.nearestDeadline,
          warnings: data.warnings,
          assumptions: data.assumptions,
          mainSteps: data.mainSteps,
          sections: data.sections,
          hasDocuments: data.hasDocuments,
          submissionsEntry: entry,
        ),
      );
    }

    Future<void> pumpEntry(WidgetTester tester, SubmissionsEntry? entry) async {
      harness.whenOutcome(withEntry(entry));
      await harness.pump(tester, surfaceSize: const Size(402, 2000));
    }

    testWidgets('подач нет — строки нет', (tester) async {
      await pumpEntry(tester, null);

      expect(find.byType(SectionLinkCard), findsNothing);
    });

    testWidgets('ждут ответа — ближайший срок ответа', (tester) async {
      await pumpEntry(
        tester,
        SubmissionsEntry(
          overdueCount: 0,
          waitingCount: 2,
          nearest: SubmissionDue(
            date: DateTime(2026, 10, 12),
            kind: SubmissionDueKind.response,
          ),
        ),
      );

      expect(find.text('Мои подачи'), findsOneWidget);
      expect(find.text('2 ждут ответа · ближайший 12 октября'), findsOneWidget);
    });

    testWidgets('ближе всех жалоба — «жалоба до D»', (tester) async {
      await pumpEntry(
        tester,
        SubmissionsEntry(
          overdueCount: 0,
          waitingCount: 1,
          nearest: SubmissionDue(
            date: DateTime(2026, 10, 16),
            kind: SubmissionDueKind.appeal,
          ),
        ),
      );

      expect(find.text('1 ждёт ответа · жалоба до 16 октября'), findsOneWidget);
    });

    testWidgets('срок вышел — строка в ошибке', (tester) async {
      await pumpEntry(
        tester,
        const SubmissionsEntry(overdueCount: 1, waitingCount: 2),
      );

      expect(find.text('Срок ответа вышел · 1 подача'), findsOneWidget);
      expect(
        tester.widget<SectionLinkCard>(find.byType(SectionLinkCard)).isError,
        isTrue,
      );
    });

    testWidgets('нажатие — «Мои подачи»; с изменениями — план перечитан', (
      tester,
    ) async {
      await pumpEntry(
        tester,
        const SubmissionsEntry(overdueCount: 0, waitingCount: 1),
      );
      harness.router.submissionsChanged = true;
      clearInteractions(harness.loadPlan);

      await tester.tap(find.text('Мои подачи'));
      await tester.pumpAndSettle();

      expect(harness.router.submissions, ['Иванов И. И.']);
      verify(() => harness.loadPlan.forget()).called(1);
    });
  });

  group('S8 в архиве (D72, SPEC AG-0046 §4)', () {
    Future<void> pumpArchive(
      WidgetTester tester, {
      PlanVersionArchive archive = PlanHarness.archive,
    }) async {
      harness.whenOutcome(
        PlanHarness.ready(PlanFixture.withDocuments(), archive: archive),
      );
      await harness.pump(
        tester,
        target: PlanHarness.archiveTarget,
        surfaceSize: const Size(402, 1500),
      );
    }

    testWidgets('шапка «Прежний план» · «дата · архив», плашка без версии', (
      tester,
    ) async {
      await pumpArchive(tester);

      expect(find.text('Прежний план'), findsOneWidget);
      expect(find.text('19 сентября · архив'), findsOneWidget);
      expect(
        find.text(
          'Это прежний план от 19 сентября. Сейчас действует обновлённый.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('версия'), findsNothing);
    });

    testWidgets('без действий, меняющих дело, и без скачивания', (
      tester,
    ) async {
      await pumpArchive(tester);

      expect(find.text('Ситуация изменилась'), findsNothing);
      expect(find.text('Скачать все'), findsNothing);
      expect(find.text('Это не так'), findsNothing);
      expect(find.text('Мои подачи'), findsNothing);
      expect(find.byIcon(AlgIcons.download), findsNothing);
      expect(find.text('НУЖНЫ ДАННЫЕ'), findsNothing);
    });

    testWidgets('документ не нажимается', (tester) async {
      await pumpArchive(tester);

      await tester.tap(find.byType(DocRow).first, warnIfMissed: false);
      await tester.pump();

      expect(harness.router.documents, isEmpty);
    });

    testWidgets('«Открыть» и «К текущему плану» — текущая S8', (tester) async {
      await pumpArchive(tester);

      await tester.tap(find.text('Открыть'));
      await tester.tap(find.text('К текущему плану'));
      await tester.pump();

      expect(harness.router.currentPlans, ['turn-v2', 'turn-v2']);
    });

    testWidgets('«Назад» — на S10', (tester) async {
      await pumpArchive(tester);

      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pump();

      expect(harness.router.backCalls, 1);
      expect(harness.router.caseCalls, 0);
    });

    testWidgets(
      'текущей версии нет в журнале — короткая плашка, без переходов',
      (tester) async {
        await pumpArchive(
          tester,
          archive: const PlanVersionArchive(version: 1),
        );

        expect(find.text('Это прежний план от 19 сентября.'), findsOneWidget);
        expect(find.text('Открыть'), findsNothing);
        expect(find.text('К текущему плану'), findsNothing);
      },
    );
  });
}
