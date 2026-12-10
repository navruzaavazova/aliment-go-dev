import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/presentation/plan_screen.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// S8 «Административный иск» (D83, SPEC AG-0047 §4, §6, §9): предупреждение
/// блока, срок по q22_3, ходатайство, PDF-инструкция в четырёх состояниях.
void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  final today = DateTime(2026, 11, 18);
  const pdfTitle = 'Скачать инструкцию по иску (PDF)';

  Future<void> pump(
    WidgetTester tester, {
    DateTime? lastReplyAt,
    PlanVersionArchive? archive,
    DateTime? archivedAt,
    bool withComplaint = true,
    List<PlanWarning>? blockWarnings,
    Size surfaceSize = const Size(402, 2400),
  }) async {
    harness.whenOutcome(
      PlanHarness.ready(
        blockWarnings == null
            ? PlanFixture.withAdminClaim(withComplaint: withComplaint)
            : PlanFixture.withAdminClaim(
                withComplaint: withComplaint,
                blockWarnings: blockWarnings,
              ),
        bank: PlanFixture.adminClaimBank,
        catalog: PlanFixture.adminClaimCatalog,
        facts: const Facts(),
        today: today,
        anchors: DeadlineAnchors(lastReply: lastReplyAt),
        archive: archive,
        archivedAt: archivedAt,
      ),
    );
    await harness.pump(tester, surfaceSize: surfaceSize);
    // Раздел без срока и с неподанным иском раскрыт по умолчанию.
    if (find.byType(GuideFileRow).evaluate().isEmpty) {
      await tester.tap(find.text('Административный иск'));
      await tester.pumpAndSettle();
    }
  }

  group('предупреждение блока', () {
    testWidgets('первым в разделе, над шагом 1; кнопка — к шагу с жалобой', (
      tester,
    ) async {
      await pump(tester, surfaceSize: const Size(402, 874));
      final alert = find.widgetWithText(
        AlertCard,
        'Досудебный этап не пройден',
      );
      await tester.scrollUntilVisible(alert, 300);

      expect(
        tester.getRect(alert).bottom,
        lessThan(tester.getRect(find.text('Оплатите госпошлину')).top),
      );

      await tester.tap(find.text('Сначала подать жалобы'));
      await tester.pumpAndSettle();

      final complaint = tester.getRect(
        find.text('Подайте жалобу начальнику ОСП'),
      );
      expect(complaint.top, greaterThanOrEqualTo(0));
      expect(complaint.bottom, lessThanOrEqualTo(874));
    });

    testWidgets('кода нет в банке — нейтральная справка без заголовка', (
      tester,
    ) async {
      await pump(
        tester,
        blockWarnings: const [
          PlanWarning(code: 'unknown_code', text: 'Текст модели'),
        ],
      );

      final note = find.widgetWithText(StepNote, 'Текст модели');
      expect(note, findsOneWidget);
      expect(tester.widget<StepNote>(note).title, isNull);
      expect(tester.widget<StepNote>(note).tone, StepNoteTone.neutral);
      expect(find.byType(AlertCard), findsNothing);
      expect(find.text('Сначала подать жалобы'), findsNothing);
    });

    testWidgets('жалоб в плане нет — без кнопки (К-40)', (tester) async {
      await pump(tester, withComplaint: false);

      expect(find.text('Досудебный этап не пройден'), findsOneWidget);
      expect(find.text('Сначала подать жалобы'), findsNothing);
    });

    testWidgets('прежняя версия — без кнопки', (tester) async {
      await pump(tester, archive: PlanHarness.archive);

      expect(find.text('Досудебный этап не пройден'), findsOneWidget);
      expect(find.text('Сначала подать жалобы'), findsNothing);
    });

    testWidgets('завершённое дело — без кнопки', (tester) async {
      await pump(tester, archivedAt: DateTime(2026, 11, 10));

      expect(find.text('Досудебный этап не пройден'), findsOneWidget);
      expect(find.text('Сначала подать жалобы'), findsNothing);
    });
  });

  group('срок иска', () {
    testWidgets('в срок — «ПОДАТЬ ДО», без ходатайства', (tester) async {
      await pump(tester, lastReplyAt: DateTime(2026, 11, 6));

      expect(find.byType(SubmitBadge), findsOneWidget);
      expect(find.text('Ходатайство о восстановлении срока'), findsNothing);
    });

    testWidgets('срок прошёл — пилюля и ходатайство с подписью', (
      tester,
    ) async {
      await pump(tester, lastReplyAt: DateTime(2026, 10, 23));

      expect(find.byType(SubmitBadge), findsNothing);
      expect(
        // Число дней — из срока шага (ответ 10 от 27.11, SPEC AG-0054 §6).
        find.widgetWithText(
          StatusPill,
          'СРОК ПОДАЧИ ПРОШЁЛ (10 РАБОЧИХ ДНЕЙ)',
        ),
        findsOneWidget,
      );
      expect(find.text('Ходатайство о восстановлении срока'), findsOneWidget);
      expect(
        find.text(
          '10 рабочих дней с последнего отказа прошли. Укажите уважительную '
          'причину и приложите доказательства',
        ),
        findsOneWidget,
      );
    });

    testWidgets('бездействие — ни срока, ни ходатайства', (tester) async {
      await pump(tester);

      expect(find.byType(SubmitBadge), findsNothing);
      expect(find.byType(StatusPill), findsNothing);
      expect(find.text('Ходатайство о восстановлении срока'), findsNothing);
    });
  });

  group('PDF-инструкция', () {
    testWidgets('обычное — без размера; скачать → «Скачано», «Открыть»', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text(pdfTitle), findsOneWidget);
      expect(find.text('PDF · для вас, в суд не подаётся'), findsOneWidget);
      // PDF — не «Открыть сайт».
      expect(find.byType(SiteButton), findsNothing);

      await tester.tap(find.text(pdfTitle));
      await tester.pumpAndSettle();

      expect(find.text('Инструкция по иску (PDF)'), findsOneWidget);
      expect(find.text('Скачано · 1,2 МБ'), findsOneWidget);

      await tester.tap(find.text('Открыть'));
      await tester.pumpAndSettle();

      expect(harness.fileOpen.opened, [FakeGuideRepository.file.path]);
    });

    testWidgets('скачивается — индикатор, строка не нажимается', (
      tester,
    ) async {
      await pump(tester);
      harness.guides.pending = Completer<GuideFile>();

      await tester.tap(find.text(pdfTitle));
      await tester.pump();

      expect(find.text('Скачивается…'), findsOneWidget);
      await tester.tap(find.text(pdfTitle));
      await tester.pump();
      expect(harness.guides.downloads, 1);

      harness.guides.pending!.complete(FakeGuideRepository.file);
      await tester.pumpAndSettle();
      expect(find.text('Скачано · 1,2 МБ'), findsOneWidget);
    });

    testWidgets('ошибка — текст error и «Повторить»', (tester) async {
      await pump(tester);
      harness.guides.failure = const NoConnectionFailure();

      await tester.tap(find.text(pdfTitle));
      await tester.pumpAndSettle();

      expect(find.text('Не скачалось. Проверьте интернет'), findsOneWidget);
      harness.guides.failure = null;
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();

      expect(find.text('Скачано · 1,2 МБ'), findsOneWidget);
      expect(harness.guides.downloads, 2);
    });

    testWidgets('файл уже на устройстве — «Скачано» при входе', (tester) async {
      harness.guides.stored['admin_claim'] = FakeGuideRepository.file;
      await pump(tester);

      expect(find.text('Скачано · 1,2 МБ'), findsOneWidget);
    });

    testWidgets('прежняя версия — PDF работает', (tester) async {
      await pump(tester, archive: PlanHarness.archive);

      await tester.tap(find.text(pdfTitle));
      await tester.pumpAndSettle();

      expect(find.text('Скачано · 1,2 МБ'), findsOneWidget);
    });
  });

  testWidgets('снимок: раздел иска — предупреждение, срок прошёл, PDF', (
    tester,
  ) async {
    await pump(tester, lastReplyAt: DateTime(2026, 10, 23));

    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/plan_admin_claim.png'),
    );
  });
}
