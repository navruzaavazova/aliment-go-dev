import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/plan_fixture.dart';
import '../support/plan_harness.dart';

/// S8: справка клиента в шаге (D82, SPEC AG-0047) — инструкция плашкой
/// и шитом, «Скопировать», ссылки с условием, шит юриста.
void main() {
  late PlanHarness harness;

  setUp(() async => harness = await PlanHarness.setUp());

  const facts = Facts(
    debtor: Debtor(fullName: 'Козлов Дмитрий Сергеевич'),
    enforcement: Enforcement(osp: Osp(name: 'Ленинский РОСП')),
  );

  Future<void> pump(
    WidgetTester tester, {
    PlanVersionArchive? archive,
    DateTime? archivedAt,
  }) async {
    harness.whenOutcome(
      PlanHarness.ready(
        PlanFixture.withStepHelp(),
        bank: PlanFixture.helpBank,
        facts: facts,
        archive: archive,
        archivedAt: archivedAt,
      ),
    );
    await harness.pump(tester, surfaceSize: const Size(402, 2600));
    // Шагов с документами нет — разделы свёрнуты (AG-0044); в архиве
    // раскрыты всегда.
    if (archive == null) {
      for (final title in <String>[
        'Административный иск',
        'Расчёт задолженности',
        'Арест и реализация',
      ]) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }
    }
  }

  testWidgets('инструкция плашкой, сайты под ней — кнопками', (tester) async {
    await pump(tester);

    final banner = find.widgetWithText(
      InfoBanner,
      'Зайдите на сайт ТУ Росимущества  своего региона.',
    );
    expect(banner, findsOneWidget);
    expect(find.widgetWithText(SiteButton, 'torgi.gov.ru'), findsOneWidget);
    expect(find.widgetWithText(SiteButton, 'ТУ Росимущества'), findsOneWidget);
    expect(
      tester.getRect(find.text('torgi.gov.ru')).top,
      greaterThan(tester.getRect(banner).bottom),
    );

    await tester.tap(find.text('ТУ Росимущества'));

    expect(harness.links.opened, [StepLink.rosimRegional]);
  });

  testWidgets('ссылки с условием — строками SiteRow со второй строкой', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(SiteRow), findsNWidgets(2));
    expect(find.text('если алименты в ТДС'), findsOneWidget);
    expect(
      find.text('если алименты в долях, а должник не работает'),
      findsOneWidget,
    );

    await tester.tap(find.text('Таблица СЗП Росстата'));

    expect(harness.links.opened, [StepLink.rosstatSalaries]);
  });

  testWidgets('плашка банка: «Математика сложная?» с кнопкой юриста', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Математика сложная?'), findsOneWidget);
    expect(find.text('Обратитесь к юристу.'), findsOneWidget);
    // Текст модели у кода из банка не показывается.
    expect(find.text('текст модели'), findsNothing);
    expect(find.text('Рекомендуем вести дело с юристом.'), findsOneWidget);
  });

  testWidgets('шит инструкции: «Скопировать» — буфер без ёлочек и тост', (
    tester,
  ) async {
    final clipboard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
        }

        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);

    await tester.tap(find.text('Как подать обращение в ТУ Росимущества'));
    await tester.pumpAndSettle();

    expect(find.text('Как подать обращение'), findsOneWidget);
    expect(find.text('В ТУ Росимущества вашего региона'), findsOneWidget);
    expect(
      find.text(
        '«Прошу сообщить (Козлов Дмитрий Сергеевич), (Ленинский РОСП)»',
      ),
      findsOneWidget,
    );
    expect(find.text('Ответ — на почту'), findsOneWidget);

    await tester.tap(find.text('Скопировать'));
    await tester.pump();

    expect(clipboard, [
      'Прошу сообщить (Козлов Дмитрий Сергеевич), (Ленинский РОСП)',
    ]);
    expect(find.text('Скопировано'), findsOneWidget);
    expect(find.text('Текст скопирован'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Скопировать'), findsOneWidget);

    await tester.tap(find.text('Открыть сайт ТУ Росимущества'));
    await tester.pumpAndSettle();

    expect(harness.links.opened, [StepLink.rosimRegional]);
    // Шит остаётся: человек вернётся к инструкции с сайта.
    expect(find.text('Как подать обращение'), findsOneWidget);
  });

  testWidgets('шит юриста: Telegram открылся — шит закрыт', (tester) async {
    await pump(tester);

    await tester.ensureVisible(find.byType(LawyerButton).first);
    await tester.tap(find.byType(LawyerButton).first);
    await tester.pumpAndSettle();

    expect(find.text('@pravogolik'), findsOneWidget);
    expect(find.text('+7 913 733 23 63'), findsOneWidget);

    await tester.tap(find.text('Написать в Telegram'));
    await tester.pumpAndSettle();

    expect(harness.lawyer.opened, [PlanLawyerChannel.telegram]);
    expect(find.text('Написать в Telegram'), findsNothing);
  });

  testWidgets('шит юриста: Max не открылся — тост, шит открыт', (tester) async {
    harness.lawyer.opens = false;
    await pump(tester);

    await tester.ensureVisible(find.byType(LawyerButton).first);
    await tester.tap(find.byType(LawyerButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Написать в Max'));
    await tester.pump();

    expect(harness.lawyer.opened, [PlanLawyerChannel.max]);
    expect(find.text('Не удалось открыть Max'), findsOneWidget);
    expect(find.text('Написать в Max'), findsOneWidget);

    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('шит юриста: повторное нажатие, пока чат открывается, — мимо', (
    tester,
  ) async {
    final pending = harness.lawyer.pending = Completer<bool>();
    await pump(tester);

    await tester.ensureVisible(find.byType(LawyerButton).first);
    await tester.tap(find.byType(LawyerButton).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Написать в Max'));
    await tester.pump();
    await tester.tap(find.text('Написать в Max'));
    await tester.tap(find.text('Написать в Telegram'));
    await tester.pump();

    expect(harness.lawyer.opened, [PlanLawyerChannel.max]);

    pending.complete(false);
    await tester.pump();

    expect(find.text('Не удалось открыть Max'), findsOneWidget);

    // Открытие закончилось — снова можно нажать.
    harness.lawyer.pending = null;
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Написать в Telegram'));
    await tester.pumpAndSettle();

    expect(harness.lawyer.opened, [
      PlanLawyerChannel.max,
      PlanLawyerChannel.telegram,
    ]);
  });

  testWidgets('прежняя версия — справка работает (SPEC AG-0047 §9)', (
    tester,
  ) async {
    await pump(tester, archive: PlanHarness.archive);

    expect(find.byType(HowToRow), findsOneWidget);
    expect(find.byType(LawyerButton), findsNWidgets(2));

    await tester.tap(find.byType(HowToRow));
    await tester.pumpAndSettle();

    expect(find.text('Как подать обращение'), findsOneWidget);
  });

  testWidgets('завершённое дело — шит юриста открывается', (tester) async {
    await pump(tester, archivedAt: DateTime(2026, 9, 20));

    await tester.ensureVisible(find.byType(LawyerButton).first);
    await tester.tap(find.byType(LawyerButton).first);
    await tester.pumpAndSettle();

    expect(find.text('Написать в Telegram'), findsOneWidget);
  });
}
