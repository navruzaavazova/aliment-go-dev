import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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

  group('лента (SPEC AG-0033 §2)', () {
    testWidgets('шапка, дни и события; вторая страница — сама', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      expect(find.text('История'), findsOneWidget);
      expect(find.text(HistoryFixture.caseTitle), findsOneWidget);
      expect(find.text('30 ОКТЯБРЯ'), findsOneWidget);
      expect(find.text('Ответ пристава: отказ'), findsOneWidget);
      expect(
        find.text('Арест счетов и имущества · жалобу — до 7 ноября'),
        findsOneWidget,
      );
      expect(find.text('План · версия 2'), findsOneWidget);
      expect(find.text('4 шага · 4 документа'), findsOneWidget);
      expect(find.text('ТЕКУЩАЯ'), findsOneWidget);
      expect(find.text('Ситуация изменилась'), findsNWidgets(2));
      expect(find.text('Таймаут'), findsOneWidget);
      expect(
        find.text('Удержания прекратились, долг вырос · 3 уточнения'),
        findsOneWidget,
      );
      expect(find.text('Подано 5 документов'), findsOneWidget);
      expect(find.text('Лично'), findsOneWidget);

      await scrollTo(tester, find.text('Дело создано'));
      expect(find.text('Ситуация описана'), findsOneWidget);
      verify(() => harness.load(any())).called(2);
    });

    testWidgets('снимок ленты', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      await expectGolden('s10_list');
    });

    testWidgets('ход раскрывается: дата, номер, уточнения и допущение', (
      tester,
    ) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(
        find.text('Удержания прекратились, долг вырос · 3 уточнения'),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('· ход 2'), findsOneWidget);
      expect(find.text('УТОЧНЕНИЯ · 3'), findsOneWidget);
      expect(find.text('Чем занимается должник?'), findsOneWidget);
      expect(find.text('Не знаю'), findsOneWidget);
      expect(find.text('Да'), findsOneWidget);
      expect(find.text('Пристав не отвечает на обращения'), findsOneWidget);
      expect(
        find.text('«Не знаю» стало допущением в версии 2.'),
        findsOneWidget,
      );
      await expectGolden('s10_turn_open');

      await tester.tap(find.textContaining('· ход 2'));
      await tester.pumpAndSettle();
      expect(find.text('УТОЧНЕНИЯ · 3'), findsNothing);
    });

    testWidgets(
      'ответ fields — без значения, пустой multi — «Ничего из этого»',
      (tester) async {
        whenBothPages();
        await harness.pump(tester);
        await scrollTo(tester, find.text('Ситуация описана'));

        await tester.tap(find.text('Ситуация описана'));
        await tester.pumpAndSettle();

        expect(find.text('Указано'), findsOneWidget);
        expect(find.text('Ничего из этого'), findsOneWidget);
        // «Не знаю» нет — строки о допущении нет.
        expect(find.textContaining('стало допущением'), findsNothing);
      },
    );

    testWidgets('вопроса нет в банке — его нет и в счётчике (ревью AG-0033)', (
      tester,
    ) async {
      harness.whenPages(
        HistoryFixture.chunk([
          HistoryTurn(
            id: 'ev-turn',
            at: HistoryFixture.today,
            digest: HistoryFixture.digest(
              index: 1,
              status: TurnStatus.ready,
              gist: 'Пристав бездействует',
              isFirst: true,
              clarificationsCount: 2,
            ),
            clarifications: const [
              Clarification(
                questionId: 'q5_6',
                answer: StringAnswerValue('yes'),
                isAssumed: false,
              ),
              Clarification(
                questionId: 'q99_1',
                answer: StringAnswerValue('yes'),
                isAssumed: false,
              ),
            ],
          ),
          HistoryFixture.created,
        ]),
      );
      await harness.pump(tester);

      expect(find.text('Пристав бездействует · 1 уточнение'), findsOneWidget);

      await tester.tap(find.text('Пристав бездействует · 1 уточнение'));
      await tester.pumpAndSettle();
      expect(find.text('УТОЧНЕНИЯ · 1'), findsOneWidget);
    });

    testWidgets('ход без уточнений не раскрывается', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(find.text('Таймаут'));
      await tester.pumpAndSettle();

      expect(find.textContaining('· ход 3'), findsNothing);
    });
  });

  group('переходы', () {
    testWidgets('текущая версия — S8, прежняя — S8 в архиве', (tester) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(find.text('План · версия 2'));
      await scrollTo(tester, find.text('План · версия 1'));
      await tester.tap(find.text('План · версия 1'));

      expect(harness.router.calls, [
        'current:mock-ready-v2',
        'version:1:2:mock-ready-v2',
      ]);
    });

    testWidgets('подача и ответ — «Мои подачи»; «Дело создано» — никуда', (
      tester,
    ) async {
      whenBothPages();
      await harness.pump(tester);

      await tester.tap(find.text('Ответ пристава: отказ'));
      await tester.tap(find.text('Подано 5 документов'));
      await scrollTo(tester, find.text('Дело создано'));
      await tester.tap(find.text('Дело создано'));

      expect(harness.router.calls, [
        'submissions:${HistoryFixture.caseTitle}:mock-ready-v2',
        'submissions:${HistoryFixture.caseTitle}:mock-ready-v2',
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
    testWidgets('черновик — «Дело создано» и подпись (SPEC §4)', (
      tester,
    ) async {
      harness.whenPages(HistoryFixture.chunk([HistoryFixture.created]));
      await harness.pump(tester);

      expect(find.text('Дело создано'), findsOneWidget);
      expect(
        find.text(
          'Когда опишете ситуацию, здесь появятся ходы разбора и версии плана.',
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
      expect(find.text('Ответ пристава: отказ'), findsOneWidget);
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
        find.text('Ответ пристава: отказ', skipOffstage: false),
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
    testWidgets('$name — без переполнения, ход раскрыт', (tester) async {
      whenBothPages();
      await harness.pump(tester, surfaceSize: size, textScale: scale);
      await scrollTo(tester, find.text('Ситуация изменилась').last);
      await tester.tap(find.text('Ситуация изменилась').last);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}
