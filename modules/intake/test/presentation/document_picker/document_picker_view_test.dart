import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  void answer(Result<AppFailure, CatalogSections> result) =>
      when(() => harness.mocks.loadDocumentCatalog(any()))
          .thenAnswer((_) async => result);

  void failWith(AppFailure failure) =>
      answer(Result<AppFailure, CatalogSections>.failure(failure));

  /// Каталог из [count] групп по [perGroup] документов — длинный список,
  /// где нижние группы за краем экрана.
  CatalogSections longCatalog({int count = 8, int perGroup = 5}) {
    final items = <CatalogItem>[
      for (var i = 0; i < count * perGroup; i++)
        CatalogItem(id: 'pet_$i', title: 'Ходатайство № $i', hasTemplate: true),
    ];

    return CatalogSections.from(
      Catalog(
        version: 'v-test',
        items: items,
        groups: [
          for (var g = 0; g < count; g++)
            CatalogGroup(
              code: 'group_$g',
              title: 'Группа $g',
              templateIds: [
                for (var i = 0; i < perGroup; i++) 'pet_${g * perGroup + i}',
              ],
            ),
        ],
      ),
    );
  }

  Iterable<SheetOptionRow> rows(WidgetTester tester) =>
      tester.widgetList<SheetOptionRow>(find.byType(SheetOptionRow));

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pump();
  }

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/document_picker_$name.png'),
  );

  testWidgets('шапка с числом документов, группы в порядке каталога', (
    tester,
  ) async {
    await harness.pumpDocumentPicker(tester);

    expect(find.text('Какой документ'), findsOneWidget);
    // Вне групп — не в счёт: 4 уникальных из 5 в items.
    expect(find.text('Каталог · 4 документа'), findsOneWidget);
    expect(find.text('Название документа'), findsOneWidget);
    expect(
      find
          .byType(SectionCaps)
          .evaluate()
          .map((e) => (e.widget as SectionCaps).title),
      [
        'Базовый алгоритм — ходатайства',
        'Базовый алгоритм — жалобы',
        '5.35.1 КоАП РФ',
        '157 УК РФ',
      ],
    );
    expect(rows(tester).map((row) => row.label), [
      CatalogFixture.calc.title,
      CatalogFixture.complaint.title,
      CatalogFixture.complaint.title,
      CatalogFixture.koap.title,
      CatalogFixture.uk.title,
    ]);
    expect(rows(tester).where((row) => row.selected), isEmpty);
    expect(find.text(CatalogFixture.outside.title), findsNothing);
  });

  testWidgets('дубль из любой группы — один и тот же документ роутеру', (
    tester,
  ) async {
    await harness.pumpDocumentPicker(tester);

    final duplicates = find.text(CatalogFixture.complaint.title);
    await tester.tap(duplicates.first);
    await tester.tap(duplicates.last);
    await tester.pump();

    expect(harness.pickerRouter.picked, [
      CatalogFixture.complaint,
      CatalogFixture.complaint,
    ]);
  });

  testWidgets('из «Изменить» — дубль отмечен во всех своих группах', (
    tester,
  ) async {
    await harness.pumpDocumentPicker(
      tester,
      currentId: CatalogFixture.complaint.id,
    );

    final selected = rows(tester).where((row) => row.selected);
    expect(selected, hasLength(2));
    expect(selected.map((row) => row.label).toSet(), {
      CatalogFixture.complaint.title,
    });
  });

  testWidgets('из «Изменить» — список прокручен к документу формы', (
    tester,
  ) async {
    answer(Result<AppFailure, CatalogSections>.success(longCatalog()));
    await harness.pumpDocumentPicker(tester, currentId: 'pet_37');

    final row = find.widgetWithText(SheetOptionRow, 'Ходатайство № 37');
    final rect = tester.getRect(row);
    final screen = Offset.zero & tester.view.physicalSize;
    expect(screen.contains(rect.topLeft), isTrue);
    expect(screen.contains(rect.bottomRight), isTrue);
  });

  testWidgets('документа формы нет в каталоге — ничего не отмечено', (
    tester,
  ) async {
    await harness.pumpDocumentPicker(tester, currentId: 'req_gone');

    expect(rows(tester).where((row) => row.selected), isEmpty);
  });

  testWidgets('поиск: без регистра, «ё» = «е», дубль один раз', (tester) async {
    await harness.pumpDocumentPicker(tester);

    await search(tester, 'ЖАЛОБА');

    expect(rows(tester).map((row) => row.label), [
      CatalogFixture.complaint.title,
    ]);
    expect(find.byType(SectionCaps), findsOneWidget);
    expect(find.text('БАЗОВЫЙ АЛГОРИТМ — ХОДАТАЙСТВА'), findsOneWidget);

    await search(tester, 'расчёт');
    expect(rows(tester).single.label, CatalogFixture.calc.title);
  });

  testWidgets('пустой поиск — только «Ничего не нашли», без действия', (
    tester,
  ) async {
    await harness.pumpDocumentPicker(tester);

    await search(tester, 'вне групп');

    expect(find.text('Ничего не нашли'), findsOneWidget);
    expect(find.byType(SheetOptionRow), findsNothing);
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('нет сети и кэша — ошибка, «Повторить» грузит снова', (
    tester,
  ) async {
    failWith(const NoConnectionFailure());
    await harness.pumpDocumentPicker(tester);

    expect(find.text('Список документов не загрузился'), findsOneWidget);
    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(find.byType(SearchField), findsNothing);

    answer(
      Result<AppFailure, CatalogSections>.success(CatalogFixture.sections),
    );
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(find.byType(SheetOptionRow), findsNWidgets(5));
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

  testWidgets('360 × 640, удвоенное название, крупный шрифт — строки ≥ 48', (
    tester,
  ) async {
    const long = CatalogItem(
      id: 'pet_long',
      title:
          'Ходатайство о запрете регистрационных действий в отношении '
          'имущества должника и его доли в совместно нажитом имуществе '
          'Ходатайство о запрете регистрационных действий в отношении '
          'имущества должника и его доли в совместно нажитом имуществе',
      hasTemplate: true,
    );
    answer(
      Result<AppFailure, CatalogSections>.success(
        CatalogSections.from(
          Catalog(
            version: 'v-test',
            items: const [long, CatalogFixture.calc],
            groups: [
              CatalogGroup(
                code: 'arrest',
                title: 'Арест и реализация имущества должника',
                templateIds: [long.id, CatalogFixture.calc.id],
              ),
            ],
          ),
        ),
      ),
    );
    await harness.pumpDocumentPicker(
      tester,
      surfaceSize: const Size(360, 640),
      textScale: 1.3,
    );

    expect(tester.takeException(), isNull);
    for (final element in find.byType(SheetOptionRow).evaluate()) {
      expect(
        tester.getSize(find.byWidget(element.widget)).height,
        greaterThanOrEqualTo(48),
      );
    }
  });

  group('снимки (D48)', () {
    testWidgets('начало каталога', (tester) async {
      await harness.pumpDocumentPicker(tester);

      await expectGolden('catalog');
    });

    testWidgets('из «Изменить», документ отмечен', (tester) async {
      await harness.pumpDocumentPicker(
        tester,
        currentId: CatalogFixture.complaint.id,
      );

      await expectGolden('change');
    });

    testWidgets('поиск', (tester) async {
      await harness.pumpDocumentPicker(tester);
      await search(tester, 'заявление');

      await expectGolden('search');
    });

    testWidgets('пустой поиск', (tester) async {
      await harness.pumpDocumentPicker(tester);
      await search(tester, 'алименты на луну');

      await expectGolden('search_empty');
    });

    testWidgets('ошибка загрузки', (tester) async {
      failWith(const NoConnectionFailure());
      await harness.pumpDocumentPicker(tester);

      await expectGolden('error');
    });
  });
}
