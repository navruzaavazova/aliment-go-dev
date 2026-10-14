import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/document_fixture.dart';
import '../support/document_harness.dart';

/// Состояния S9 (SPEC AG-0021 §1): каждое — на данных, а не флаге экрана.
void main() {
  late DocumentHarness harness;

  setUp(() async => harness = await DocumentHarness.setUp());

  final ready = RenderedDocumentReady(
    documentId: DocumentFixture.documentId,
    file: DocumentFixture.link,
  );

  AppButton button(WidgetTester tester, String label) => tester.widget(
    find.ancestor(of: find.text(label), matching: find.byType(AppButton)),
  );

  Future<void> pumpArrest(WidgetTester tester) async {
    harness.mocks.whenLoaded(
      const DocumentNeedsFields(
        DocumentFixture.passport,
        fields: DocumentFixture.arrestFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester);
  }

  Future<void> fillProperty(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Известное имущество должника'),
      'Автомобиль Toyota Camry, 2019',
    );
    await tester.pump();
  }

  testWidgets('S9-missing — паспорт, поля, кнопка выключена', (tester) async {
    await pumpArrest(tester);

    expect(find.text('Документ'), findsOneWidget);
    expect(find.text('Шаг 2 · базовые ходатайства'), findsOneWidget);
    expect(find.text('НУЖНЫ ДАННЫЕ · 1 ПОЛЕ'), findsOneWidget);
    expect(find.text(DocumentFixture.passport.title), findsOneWidget);
    expect(find.text('Пристав Смирнова А. В., Тверской ОСП'), findsOneWidget);
    expect(find.text('16 РАБОЧИХ ДНЕЙ'), findsOneWidget);
    expect(find.text('ДОЗАПОЛНИТЕ'), findsOneWidget);
    expect(find.text('Место работы должника · необязательно'), findsOneWidget);
    expect(
      find.text(
        'Если оставить пустым, абзац об аресте зарплаты не войдёт в документ.',
      ),
      findsOneWidget,
    );
    expect(button(tester, 'Сформировать документ').onTap, isNull);
  });

  testWidgets('S9-filled — обязательное есть, кнопка включена', (tester) async {
    await pumpArrest(tester);
    await fillProperty(tester);

    expect(button(tester, 'Сформировать документ').onTap, isNotNull);
    expect(find.text('НУЖНЫ ДАННЫЕ · 1 ПОЛЕ'), findsOneWidget);
  });

  testWidgets('S9-pii — группы реквизитов и плашка «не сохраняются»', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      const DocumentNeedsFields(
        DocumentFixture.passport,
        fields: DocumentFixture.piiFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester, target: DocumentFixture.piiTarget);

    expect(find.text('НУЖНЫ ДАННЫЕ · 4 ПОЛЯ'), findsOneWidget);
    expect(find.text('ПАСПОРТ ВЗЫСКАТЕЛЯ'), findsOneWidget);
    expect(find.text('КУДА ПЕРЕЧИСЛЯТЬ АЛИМЕНТЫ'), findsOneWidget);
    expect(find.text('ДОЗАПОЛНИТЕ'), findsNothing);
    expect(find.byType(DateField), findsOneWidget);
    expect(
      find.text(
        'Данные попадут только в этот документ и не сохраняются в приложении.',
      ),
      findsOneWidget,
    );
  });

  Future<void> pumpComplaint(
    WidgetTester tester, {
    List<MissingField> fields = DocumentFixture.complaintFields,
    Uri? regionSite,
  }) async {
    harness.mocks.whenLoaded(
      DocumentNeedsFields(
        DocumentFixture.complaintPassport,
        fields: fields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
        regionSite: regionSite,
      ),
    );
    await harness.pump(tester, target: DocumentFixture.complaintTarget);
  }

  testWidgets('жалоба 2-го уровня — плашка ГУФССП с «Открыть сайт», '
      'плашка «только в этот документ», multiline (AG-0026)', (tester) async {
    await pumpComplaint(tester, regionSite: DocumentFixture.regionSite);

    expect(find.text('ГУФССП ВАШЕГО РЕГИОНА'), findsOneWidget);
    expect(find.text('ЕСЛИ ЕСТЬ ЧТО ДОБАВИТЬ'), findsOneWidget);
    expect(find.textContaining('Адрес и руководитель ГУФССП'), findsOneWidget);
    expect(find.text('Попадёт только в этот документ.'), findsOneWidget);
    // Реквизитов взыскателя нет — их плашки тоже.
    expect(find.textContaining('не сохраняются в приложении'), findsNothing);
    expect(find.byType(AppTextArea), findsNWidgets(2));
    expect(
      find.text('Новые обстоятельства о должнике · необязательно'),
      findsOneWidget,
    );

    await tester.tap(find.text('Открыть сайт'));
    await tester.pump();

    verify(() => harness.mocks.links.openRegionSite(DocumentFixture.regionSite))
        .called(1);
  });

  testWidgets('регион не выбран — название ГУФССП полем, кнопки сайта нет', (
    tester,
  ) async {
    await pumpComplaint(
      tester,
      fields: const [
        DocumentFixture.ufsspName,
        DocumentFixture.ufsspAddress,
        DocumentFixture.ufsspHead,
      ],
    );

    expect(find.text('ГУФССП ВАШЕГО РЕГИОНА'), findsOneWidget);
    expect(find.textContaining('Адрес и руководитель ГУФССП'), findsOneWidget);
    expect(find.text('Открыть сайт'), findsNothing);
    expect(
      find.widgetWithText(AppTextField, 'Название ГУФССП'),
      findsOneWidget,
    );
  });

  testWidgets('плашка — по notice, а не по тексту группы; незнакомый — без', (
    tester,
  ) async {
    const plain = MissingField(
      field: 'enforcement.ufssp.address',
      label: 'Адрес ГУФССП',
      isRequired: true,
      kind: MissingFieldKind.text,
      group: 'ГУФССП вашего региона',
      isTransient: false,
      notice: MissingFieldNotice.unknown,
    );
    await pumpComplaint(
      tester,
      fields: const [plain, DocumentFixture.ufsspHead],
      regionSite: DocumentFixture.regionSite,
    );

    expect(find.text('ГУФССП ВАШЕГО РЕГИОНА'), findsOneWidget);
    expect(find.byType(InfoBanner), findsNothing);
  });

  testWidgets('S9-building — кнопка в загрузке, «Назад» нет', (tester) async {
    final pending = Completer<Result<AppFailure, void>>();
    when(() => harness.mocks.saveFields(any()))
        .thenAnswer((_) => pending.future);
    await pumpArrest(tester);
    await fillProperty(tester);

    await tester.tap(find.text('Сформировать документ'));
    await tester.pump();

    expect(button(tester, 'Сформировать документ').isLoading, isTrue);
    expect(find.byTooltip('Назад'), findsNothing);
    expect(find.bySemanticsLabel('Назад'), findsNothing);

    pending.complete(const Result.failure(NoConnectionFailure()));
    await tester.pumpAndSettle();
  });

  testWidgets('S9-build-error — тост с повтором, поле цело', (tester) async {
    when(() => harness.mocks.saveFields(any()))
        .thenAnswer((_) async => const Result.success(null));
    when(() => harness.mocks.renderDocument(any()))
        .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
    await pumpArrest(tester);
    await fillProperty(tester);

    await tester.tap(find.text('Сформировать документ'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Не удалось собрать документ. Проверьте интернет и повторите'),
      findsOneWidget,
    );
    expect(find.text('Автомобиль Toyota Camry, 2019'), findsOneWidget);
    await tester.pumpAndSettle(Toast.displayDuration);
  });

  testWidgets('S9-ready — «Поделиться» и «Скачать .docx», полей нет', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      DocumentRendered(
        DocumentFixture.passport,
        file: DocumentFixture.file,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    when(() => harness.mocks.fetchFile(any()))
        .thenAnswer((_) async => Result.success(DocumentFixture.bytes));
    when(() => harness.mocks.saveDocument(any()))
        .thenAnswer((_) async => const Result.success(FileSaveResult.saved));
    await harness.pump(tester);

    expect(find.text('ГОТОВ К ПОДАЧЕ'), findsOneWidget);
    expect(find.text('Поделиться'), findsOneWidget);
    expect(button(tester, 'Скачать .docx').variant, ButtonVariant.primaryGlow);
    expect(find.byType(AppTextField), findsNothing);

    await tester.tap(find.text('Скачать .docx'));
    await tester.pumpAndSettle();

    verify(() => harness.mocks.saveDocument(any())).called(1);
  });

  testWidgets('S9-ready после сборки — правка поля возвращает дозаполнение', (
    tester,
  ) async {
    when(() => harness.mocks.saveFields(any()))
        .thenAnswer((_) async => const Result.success(null));
    when(() => harness.mocks.renderDocument(any()))
        .thenAnswer((_) async => Result.success(ready));
    await pumpArrest(tester);
    await fillProperty(tester);
    await tester.tap(find.text('Сформировать документ'));
    await tester.pumpAndSettle();

    expect(find.text('ГОТОВ К ПОДАЧЕ'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(AppTextField, 'Известное имущество должника'),
      'Дача',
    );
    await tester.pump();

    expect(find.text('Сформировать документ'), findsOneWidget);
    expect(find.text('ГОТОВ К ПОДАЧЕ'), findsNothing);
  });

  testWidgets('S9-dl-error — тост «Файл не сохранился»', (tester) async {
    harness.mocks.whenLoaded(
      DocumentRendered(
        DocumentFixture.passport,
        file: DocumentFixture.file,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    when(() => harness.mocks.fetchFile(any()))
        .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
    await harness.pump(tester);

    await tester.tap(find.text('Поделиться'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Файл не сохранился. Повторите или выберите «Поделиться»'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(Toast.displayDuration);
  });

  testWidgets('S9-wait — «Когда подавать», «Шаблона пока нет», без кнопок', (
    tester,
  ) async {
    harness.mocks.whenLoaded(
      const DocumentWaiting(
        DocumentFixture.waitPassport,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester);

    expect(find.text('ШАБЛОН ГОТОВИТСЯ'), findsOneWidget);
    expect(find.text('Когда подавать'), findsOneWidget);
    expect(find.text('Срок ответа'), findsNothing);
    expect(find.text('Шаблона пока нет'), findsOneWidget);
    expect(find.byType(StickyActionBar), findsNothing);
  });

  testWidgets('422 — текст бэкенда у поля', (tester) async {
    when(() => harness.mocks.saveFields(any())).thenAnswer(
      (_) async => Result.failure(
        FieldValidationFailure(
          fields: const ['debtor_profile.known_property'],
          fieldMessages: const {
            'debtor_profile.known_property': 'Опишите имущество словами',
          },
        ),
      ),
    );
    await pumpArrest(tester);
    await fillProperty(tester);

    await tester.tap(find.text('Сформировать документ'));
    await tester.pumpAndSettle();

    expect(find.text('Опишите имущество словами'), findsOneWidget);
  });

  testWidgets('ошибка открытия — «Повторить»; 404 — только назад', (
    tester,
  ) async {
    harness.mocks.whenLoadFails(const NoConnectionFailure());
    await harness.pump(tester);

    expect(find.text('Не удалось открыть документ'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);

    await tester.tap(find.text('Вернуться к плану'));
    await tester.pump();
    expect(harness.router.backs, [false]);
  });

  testWidgets('системная «назад» — на S8', (tester) async {
    harness.mocks.whenLoaded(
      const DocumentWaiting(
        DocumentFixture.waitPassport,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
    await harness.pump(tester);

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(harness.router.backs, [false]);
  });
}
