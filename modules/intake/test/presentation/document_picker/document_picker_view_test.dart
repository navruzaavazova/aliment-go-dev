import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  void failWith(AppFailure failure) => when(
    () => harness.mocks.loadCatalog(any()),
  ).thenAnswer((_) async => Result<AppFailure, Catalog>.failure(failure));

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/document_picker_$name.png'),
  );

  testWidgets('список каталога в его порядке, документы без шаблона тоже', (
    tester,
  ) async {
    await harness.pumpDocumentPicker(tester);

    expect(find.text('Какой документ'), findsOneWidget);
    final titles = tester
        .widgetList<SheetOptionRow>(find.byType(SheetOptionRow))
        .map((row) => row.label);
    expect(titles, CatalogFixture.catalog.items.map((item) => item.title));
    expect(
      tester
          .widgetList<SheetOptionRow>(find.byType(SheetOptionRow))
          .where((row) => row.selected),
      isEmpty,
    );
  });

  testWidgets('из «Изменить» — текущий документ отмечен', (tester) async {
    await harness.pumpDocumentPicker(tester, currentId: CatalogFixture.koap.id);

    expect(
      tester
          .widget<SheetOptionRow>(
            find.widgetWithText(SheetOptionRow, CatalogFixture.koap.title),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('тап по документу — выбор уходит роутеру', (tester) async {
    await harness.pumpDocumentPicker(tester);

    await tester.tap(find.text(CatalogFixture.complaint.title));
    await tester.pump();

    expect(harness.pickerRouter.picked, [CatalogFixture.complaint]);
  });

  testWidgets('нет сети и кэша — ошибка, «Повторить» грузит снова', (
    tester,
  ) async {
    failWith(const NoConnectionFailure());
    await harness.pumpDocumentPicker(tester);

    expect(find.text('Список документов не загрузился'), findsOneWidget);
    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);

    when(() => harness.mocks.loadCatalog(any())).thenAnswer(
      (_) async => Result<AppFailure, Catalog>.success(CatalogFixture.catalog),
    );
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(find.byType(SheetOptionRow), findsNWidgets(4));
  });

  testWidgets('сервер ответил ошибкой — «что-то пошло не так»', (tester) async {
    failWith(const CustomFailure(message: 'server error'));
    await harness.pumpDocumentPicker(tester);

    expect(
      find.text('Что-то пошло не так. Попробуйте ещё раз'),
      findsOneWidget,
    );
  });

  testWidgets('«назад» — ничего не выбрано', (tester) async {
    await harness.pumpDocumentPicker(tester);

    await tester.tap(find.byIcon(AlgIcons.arrowBack));
    await tester.pump();

    expect(harness.pickerRouter.closeCalls, 1);
    expect(harness.pickerRouter.picked, isEmpty);
  });

  group('снимки (D48)', () {
    testWidgets('список, документ отмечен', (tester) async {
      await harness.pumpDocumentPicker(
        tester,
        currentId: CatalogFixture.calc.id,
      );

      await expectGolden('list');
    });

    testWidgets('ошибка загрузки', (tester) async {
      failWith(const NoConnectionFailure());
      await harness.pumpDocumentPicker(tester);

      await expectGolden('error');
    });
  });
}
