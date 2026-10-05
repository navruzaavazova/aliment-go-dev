import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/di.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_navigation.dart';

/// Каталог без сети: два документа, второй — по 5.35.1 КоАП.
class _FakeCatalogRepository implements CatalogRepository {
  static const calc = CatalogItem(
    id: 'pet_debt_calc',
    title: 'Ходатайство о расчёте задолженности',
    hasTemplate: true,
    category: 'base_petitions',
  );
  static const koap = CatalogItem(
    id: 'req_koap_5_35_1',
    title: 'Заявление по 5.35.1 КоАП',
    hasTemplate: true,
    category: 'koap_5_35_1',
  );

  @override
  Future<Catalog> get({Set<String> ensureIds = const {}}) async =>
      Catalog(version: 'v-test', items: const [calc, koap]);
}

/// Выбор документа и форма подачи S4.5b поверх списка дел — на настоящем
/// графе роутов (AG-0019).
void main() {
  late MockTokensService tokensService;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: false);
    GetIt.instance
      ..unregister<CatalogRepository>()
      ..registerFactory<CatalogRepository>(_FakeCatalogRepository.new);
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  /// «Добавить подачу» — как его откроет S4.5: выбор документа без
  /// текущего, ждём итог формы.
  Future<SubmissionFormResult?> openPicker(AppRouter router) =>
      router.push<SubmissionFormResult>(SubmissionDocumentPickerRoute());

  testWidgets('выбор → форма → «Сохранить»: оба экрана сняты, итог — подача', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    final result = openPicker(router);
    await tester.pumpAndSettle();

    await tapText(tester, _FakeCatalogRepository.calc.title);
    expect(stackOf(router).last, SubmissionFormRoute.name);

    await tester.enterText(find.byType(EditableText).first, '01062024');
    await tapText(tester, 'Сохранить подачу');

    expect(stackOf(router), <String?>[CasesStubRoute.name]);
    expect(
      await result,
      SubmissionSaved(
        Submission(
          templateId: _FakeCatalogRepository.calc.id,
          submittedAt: DateTime(2024, 6),
          deliveredAt: DateTime(2024, 6),
          channel: SubmissionChannel.inPerson,
        ),
      ),
    );
  });

  testWidgets('«назад» с новой формы — в выбор документа (SPEC §2)', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    unawaited(openPicker(router));
    await tester.pumpAndSettle();

    await tapText(tester, _FakeCatalogRepository.calc.title);
    await tester.tap(find.byIcon(AlgIcons.arrowBack));
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[
      CasesStubRoute.name,
      SubmissionDocumentPickerRoute.name,
    ]);
  });

  testWidgets('«Изменить» — выбор поверх формы, документ сменился', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    unawaited(openPicker(router));
    await tester.pumpAndSettle();
    await tapText(tester, _FakeCatalogRepository.calc.title);

    await tapText(tester, 'Изменить');
    expect(stackOf(router).last, SubmissionDocumentPickerRoute.name);
    // Текущий документ отмечен.
    expect(
      tester
          .widget<SheetOptionRow>(
            find.widgetWithText(
              SheetOptionRow,
              _FakeCatalogRepository.calc.title,
            ),
          )
          .selected,
      isTrue,
    );

    await tapText(tester, _FakeCatalogRepository.koap.title);

    expect(stackOf(router), <String?>[
      CasesStubRoute.name,
      SubmissionDocumentPickerRoute.name,
      SubmissionFormRoute.name,
    ]);
    expect(find.text(_FakeCatalogRepository.koap.title), findsOneWidget);
    expect(find.text('Немотивированный отказ'), findsOneWidget);
  });

  testWidgets('правка: «Удалить» в подтверждении — форма закрыта с итогом', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    final result = router.push<SubmissionFormResult>(
      SubmissionFormRoute(
        args: SubmissionFormArgs.edit(
          submission: Submission(
            templateId: _FakeCatalogRepository.calc.id,
            submittedAt: DateTime(2024, 6),
            deliveredAt: DateTime(2024, 6),
            channel: SubmissionChannel.inPerson,
          ),
          item: _FakeCatalogRepository.calc,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tapText(tester, 'Удалить подачу');
    await tapText(tester, 'Удалить');

    expect(stackOf(router), <String?>[CasesStubRoute.name]);
    expect(await result, const SubmissionDeleted());
  });
}
