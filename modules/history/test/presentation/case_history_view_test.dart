import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/entities/history_document_place.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/history_fixture.dart';
import '../support/history_harness.dart';

void main() {
  late HistoryHarness harness;

  setUp(() async => harness = await HistoryHarness.setUp());

  void whenBothPages() => harness.whenPages(
    HistoryFixture.chunk(HistoryFixture.firstPage, nextCursor: 'page2'),
    second: HistoryFixture.chunk(HistoryFixture.secondPage),
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) => tester
      .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable));

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  Finder rowOf(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(HistoryEventRow),
  );

  group('лента (SPEC AG-0046 §1–2, D79)', () {
    testWidgets('шапка, дни и события; вторая страница — сама', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      expect(find.text('История'), findsOneWidget);
      expect(find.text(HistoryFixture.caseTitle), findsOneWidget);
      expect(find.text('28 ОКТЯБРЯ'), findsOneWidget);
      expect(find.text('Получен отказ пристава'), findsOneWidget);
      expect(
        find.text('Арест счетов и имущества · жалобу — до 7 ноября'),
        findsOneWidget,
      );
      expect(find.text('План обновлён'), findsOneWidget);
      expect(find.text('4 шага · 4 документа'), findsOneWidget);
      expect(
        find.text(
          'Подготовлен документ «Заявление о привлечении к административной '
          'ответственности (ст. 5.35.1 КоАП)»',
        ),
        findsOneWidget,
      );
      expect(find.text('Подготовлены документы (4 шт.)'), findsOneWidget);

      await scrollTo(tester, find.text('Поданы документы (7 шт.)'));
      expect(find.text('Лично и почтой'), findsOneWidget);

      await scrollTo(tester, find.text('Дело создано'));
      expect(find.text('План составлен'), findsOneWidget);
      verify(() => harness.load(any())).called(2);
    });

    testWidgets('ходов разбора нет — ни с каким исходом', (tester) async {
      whenBothPages();
      await harness.pump(tester);
      await scrollTo(tester, find.text('Дело создано'));

      // 30 октября был только ход с таймаутом — дня в ленте нет.
      expect(find.text('30 ОКТЯБРЯ', skipOffstage: false), findsNothing);
      expect(
        find.byIcon(AlgIcons.chatBubble, skipOffstage: false),
        findsNothing,
      );
      for (final text in [
        'Ситуация описана',
        'Ситуация изменилась',
        'Таймаут',
        'ТЕКУЩАЯ',
      ]) {
        expect(find.textContaining(text, skipOffstage: false), findsNothing);
      }
    });

    testWidgets('первая страница из одних ходов — подвал догружает следующую', (
      tester,
    ) async {
      final onlyTurns = [HistoryFixture.firstPage.first];
      harness.whenPages(
        HistoryFixture.chunk(onlyTurns, nextCursor: 'page2'),
        second: HistoryFixture.chunk(HistoryFixture.secondPage),
      );
      await harness.pump(tester);

      verify(
        () => harness.load(
          const LoadCaseHistoryParams(
            caseId: HistoryFixture.caseId,
            cursor: 'page2',
          ),
        ),
      ).called(1);
      expect(find.text('Дело создано'), findsOneWidget);
      expect(find.byType(HistoryEventRow), findsOneWidget);
    });

    testWidgets('версии плана — с шевроном, без пилюли «Текущая»', (
      tester,
    ) async {
      whenBothPages();
      await harness.pump(tester);
      await scrollTo(tester, find.text('План составлен'));

      for (final title in ['План обновлён', 'План составлен']) {
        expect(
          tester.widget<HistoryEventRow>(rowOf(title)).trailing,
          isA<HistoryEventChevron>(),
        );
      }
      expect(find.byType(StatusPill), findsNothing);
    });

    testWidgets('снимок ленты', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      await expectGolden('s10_list');
    });

    testWidgets('все виды ответа, неизвестный и «Подан 1 документ»', (
      tester,
    ) async {
      harness.whenPages(HistoryFixture.chunk(HistoryFixture.responsesPage));
      await harness.pump(tester, surfaceSize: const Size(402, 1400));

      expect(find.text('Получен отказ пристава'), findsOneWidget);
      expect(find.text('Получена отписка пристава'), findsOneWidget);
      expect(find.text('Получена справка от пристава'), findsOneWidget);
      expect(find.text('Получено уведомление от пристава'), findsOneWidget);
      expect(find.text('Пристав выполнил требование'), findsOneWidget);
      expect(find.text('Получен ответ пристава'), findsOneWidget);
      expect(
        find.text(
          'Заявление о привлечении к административной ответственности '
          '(ст. 5.35.1 КоАП) · жалобу — до 20 ноября',
        ),
        findsOneWidget,
      );
      expect(find.text('Подан 1 документ'), findsOneWidget);
      expect(find.text('Почтой'), findsOneWidget);
      expect(find.text('План составлен'), findsOneWidget);
      expect(find.text('10 шагов · 14 документов'), findsOneWidget);
      // Ход был — подписи черновика нет.
      expect(find.textContaining('Когда опишете ситуацию'), findsNothing);
      await expectGolden('s10_responses');
    });

    testWidgets('тон error — у отказа и отписки, muted — у остальных', (
      tester,
    ) async {
      harness.whenPages(HistoryFixture.chunk(HistoryFixture.responsesPage));
      await harness.pump(tester, surfaceSize: const Size(402, 1400));

      HistoryEventTone? toneOf(String title) =>
          tester.widget<HistoryEventRow>(rowOf(title)).tone;

      expect(toneOf('Получен отказ пристава'), HistoryEventTone.error);
      expect(toneOf('Получена отписка пристава'), HistoryEventTone.error);
      for (final title in [
        'Получена справка от пристава',
        'Получено уведомление от пристава',
        'Пристав выполнил требование',
        'Получен ответ пристава',
      ]) {
        expect(toneOf(title), HistoryEventTone.muted);
      }
    });

    testWidgets('подготовленные документы: название, без него, N шт. (D80)', (
      tester,
    ) async {
      HistoryDocumentsPrepared prepared(String id, List<String> ids) =>
          HistoryDocumentsPrepared(
            id: id,
            at: HistoryFixture.today,
            templateIds: ids,
          );
      harness.whenPages(
        HistoryFixture.chunk([
          prepared('titled', const ['pet_arrest_accounts_property']),
          prepared('untitled', const ['pet_unknown']),
          prepared('set', const [
            'pet_arrest_accounts_property',
            'pet_unknown',
          ]),
          HistoryFixture.created,
        ]),
      );
      await harness.pump(tester);

      for (final title in [
        'Подготовлен документ «Арест счетов и имущества»',
        'Подготовлен документ',
        'Подготовлены документы (2 шт.)',
      ]) {
        final row = tester.widget<HistoryEventRow>(rowOf(title));
        expect(row.icon, AlgIcons.description, reason: title);
        expect(row.tone, HistoryEventTone.accent, reason: title);
        expect(row.subtitle, isNull, reason: title);
        expect(row.trailing, isA<HistoryEventChevron>(), reason: title);
      }
    });

    testWidgets('подачи: подпись по каналам, unknown — без подписи', (
      tester,
    ) async {
      HistorySubmission submission(
        String id,
        int day,
        Set<SubmissionChannel> c,
      ) => HistorySubmission(
        id: id,
        at: HistoryFixture.today.subtract(Duration(days: day)),
        count: 2,
        channels: c,
      );
      harness.whenPages(
        HistoryFixture.chunk([
          submission('in-person', 1, const {SubmissionChannel.inPerson}),
          submission('post', 2, const {SubmissionChannel.post}),
          submission('unknown', 3, const {SubmissionChannel.unknown}),
          submission('both', 4, const {
            SubmissionChannel.inPerson,
            SubmissionChannel.post,
            SubmissionChannel.unknown,
          }),
          HistoryFixture.created,
        ]),
      );
      await harness.pump(tester, surfaceSize: const Size(402, 1400));

      final rows = tester
          .widgetList<HistoryEventRow>(
            find.ancestor(
              of: find.text('Поданы документы (2 шт.)'),
              matching: find.byType(HistoryEventRow),
            ),
          )
          .map((row) => row.subtitle)
          .toList();
      expect(rows, ['Лично', 'Почтой', null, 'Лично и почтой']);
    });
  });

  group('переходы', () {
    testWidgets('текущая версия — S8, прежняя — S8 в архиве', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(find.text('План обновлён'));
      await scrollTo(tester, find.text('План составлен'));
      await tester.tap(find.text('План составлен'));

      expect(harness.router.calls, [
        'current:mock-ready-v2',
        'version:1:mock-ready-v2',
      ]);
    });

    testWidgets('подачи и ответ — «Мои подачи»; «Дело создано» — никуда', (
      tester,
    ) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(find.text('Получен отказ пристава'));
      await scrollTo(tester, find.text('Поданы документы (7 шт.)'));
      await tester.tap(find.text('Поданы документы (7 шт.)'));
      await scrollTo(tester, find.text('Дело создано'));
      await tester.tap(find.text('Дело создано'));

      expect(harness.router.calls, [
        'submissions:${HistoryFixture.caseTitle}:mock-ready-v2',
        'submissions:${HistoryFixture.caseTitle}:mock-ready-v2',
      ]);
    });

    testWidgets('документ — S9 по месту, набор — текущий S8 (D80)', (
      tester,
    ) async {
      whenBothPages();
      when(() => harness.resolveDocument(any())).thenAnswer(
        (_) async => const Result.success(
          HistoryDocumentFromCatalog(turnId: 'mock-ready-v2'),
        ),
      );
      await harness.pump(tester);

      await tester.tap(find.textContaining('Подготовлен документ «'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Подготовлены документы (4 шт.)'));
      await tester.pumpAndSettle();

      expect(harness.router.calls, [
        'document:pet_admin_liability:HistoryDocumentFromCatalog:mock-ready-v2',
        'current:mock-ready-v2',
      ]);
    });

    testWidgets('«назад» в шапке', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(find.bySemanticsLabel('Назад'));

      expect(harness.router.calls, ['back']);
    });
  });

  group('состояния', () {
    testWidgets('черновик — «Дело создано» и подпись (SPEC AG-0046 §3)', (
      tester,
    ) async {
      harness.whenPages(HistoryFixture.chunk([HistoryFixture.created]));
      await harness.pump(tester);

      expect(find.text('Дело создано'), findsOneWidget);
      expect(
        find.text(
          'Когда опишете ситуацию, здесь появятся план, подачи и ответы '
          'пристава.',
        ),
        findsOneWidget,
      );
      await expectGolden('s10_draft');
    });

    testWidgets('нет сети — «Нет связи» и «Повторить»', (tester) async {
      harness.whenFailure(const NoConnectionFailure());
      await harness.pump(tester);

      expect(find.text('Нет связи'), findsOneWidget);
      await expectGolden('s10_offline');

      whenBothPages();
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      expect(find.text('Получен отказ пристава'), findsOneWidget);
    });

    testWidgets('5xx — «Не удалось загрузить историю»', (tester) async {
      harness.whenFailure(
        const ServerFailure<Object>(statusCode: 500, model: 'boom'),
      );
      await harness.pump(tester);

      expect(find.text('Не удалось загрузить историю'), findsOneWidget);
    });

    testWidgets('404 — «Дело не найдено» и к списку дел', (tester) async {
      harness.whenFailure(const CaseNotFoundFailure());
      await harness.pump(tester);

      await tester.tap(find.text('К списку дел'));

      expect(harness.router.calls, ['cases']);
    });

    testWidgets('страница не догрузилась — показанное и «Повторить»', (
      tester,
    ) async {
      when(() => harness.load(any())).thenAnswer((invocation) async {
        final first = invocation.positionalArguments.single;

        return first == HistoryHarnessParams.firstPage
            ? Result.success(
                HistoryFixture.chunk(
                  HistoryFixture.firstPage,
                  nextCursor: 'page2',
                ),
              )
            : const Result.failure(NoConnectionFailure());
      });
      await harness.pump(tester);
      await scrollTo(tester, find.text('Не удалось загрузить ещё'));

      expect(
        find.text('Получен отказ пристава', skipOffstage: false),
        findsOneWidget,
      );

      whenBothPages();
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Дело создано'));
      expect(find.text('Не удалось загрузить ещё'), findsNothing);
    });
  });

  for (final (String name, Size size, double scale) in <(String, Size, double)>[
    ('360 × 640', const Size(360, 640), 1),
    ('шрифт ×2', const Size(402, 874), 2),
  ]) {
    testWidgets('$name — без переполнения, длинные названия', (tester) async {
      harness.whenPages(HistoryFixture.chunk(HistoryFixture.responsesPage));
      await harness.pump(tester, surfaceSize: size, textScale: scale);
      await scrollTo(tester, find.text('Дело создано'));

      expect(tester.takeException(), isNull);
    });
  }
}
