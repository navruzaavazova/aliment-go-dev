import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  final editArgs = SubmissionFormArgs.edit(
    submission: Submission(
      templateId: CatalogFixture.calc.id,
      submittedAt: DateTime(2024, 6),
      deliveredAt: DateTime(2024, 6),
      channel: SubmissionChannel.inPerson,
      response: SubmissionResponse.formalReply,
      responseAt: DateTime(2024, 6, 20),
    ),
    item: CatalogFixture.calc,
  );

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('новая: «Лично», одна дата, «Ответа пока нет», без удаления', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    expect(find.text('Подача'), findsOneWidget);
    expect(find.text('Что уже подавалось'), findsOneWidget);
    expect(find.text(CatalogFixture.calc.title), findsOneWidget);
    expect(find.byType(DateField), findsOneWidget);
    expect(find.text('Дата подачи'), findsOneWidget);
    expect(
      find.textContaining('Госуслуги как канал не учитываем'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<SheetOptionRow>(
            find.widgetWithText(SheetOptionRow, 'Ответа пока нет'),
          )
          .selected,
      isTrue,
    );
    expect(find.text('Дата получения ответа (копии)'), findsNothing);
    expect(find.text('Удалить подачу'), findsNothing);
    // Госуслуг нет ни в каналах, ни в ответах (SPEC §8).
    expect(find.text('Госуслуги'), findsNothing);
  });

  testWidgets('«Почтой» — две даты; назад «Лично» — дата отправки на месте', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await tapText(tester, 'Почтой');
    expect(find.text('Дата отправки'), findsOneWidget);
    expect(find.text('Дата вручения'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, '14082024');
    await tapText(tester, 'Лично под штамп');

    expect(find.text('Дата подачи'), findsOneWidget);
    expect(find.text('14.08.2024'), findsOneWidget);
  });

  testWidgets('выбран ответ — появляется «Дата ответа»', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await tapText(tester, 'Отписка — ответили не по существу');

    expect(find.text('Дата получения ответа (копии)'), findsOneWidget);
  });

  testWidgets('отписка — вид, номер и суть; лист сути ставит значение', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );
    expect(find.text('Вид ответа · необязательно'), findsNothing);

    await tapText(tester, 'Отписка — ответили не по существу');

    expect(find.text('Вид ответа · необязательно'), findsOneWidget);
    expect(find.text('Номер документа · необязательно'), findsOneWidget);
    expect(find.text('Суть ответа · необязательно'), findsOneWidget);
    expect(find.byType(AppTextArea), findsNothing);

    await tapText(tester, 'Выберите из списка');
    expect(find.byType(OptionSheet<ResponseEssence>), findsOneWidget);
    await tapText(tester, 'Иное');

    expect(find.byType(OptionSheet<ResponseEssence>), findsNothing);
    expect(find.text('Иное'), findsOneWidget);
    expect(find.byType(AppTextArea), findsOneWidget);
  });

  testWidgets('«Ответа пока нет» — блока реквизитов нет (ревью)', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    expect(find.text('Номер документа · необязательно'), findsNothing);
    expect(find.text('Вид ответа · необязательно'), findsNothing);

    await tapText(tester, 'Требование выполнено');

    expect(find.text('Номер документа · необязательно'), findsOneWidget);
    expect(find.text('Вид ответа · необязательно'), findsNothing);
    expect(find.text('Суть ответа · необязательно'), findsNothing);
  });

  testWidgets('«Почтой» — поле идентификатора, лично — нет', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );
    expect(find.text('Почтовый идентификатор'), findsNothing);

    await tapText(tester, 'Почтой');

    expect(find.text('Почтовый идентификатор'), findsOneWidget);
  });

  testWidgets('5.35.1 КоАП — два вида отказа и подпись, «Отказа» нет', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.koap),
    );

    expect(
      find.text(
        'Постановление об отказе в удовлетворении ходатайства (в рамках ФЗ-229)',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Определение об отказе в возбуждении дела (по КоАП)'),
      findsOneWidget,
    );
    expect(find.text('Отказ'), findsNothing);
    expect(
      find.textContaining('От вида отказа зависит, куда жаловаться'),
      findsOneWidget,
    );
  });

  testWidgets('«Сохранить» с пустой датой — ошибка, итога нет', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await tapText(tester, 'Сохранить подачу');

    expect(
      find.text('Без даты не посчитать, сколько ждать ответа'),
      findsOneWidget,
    );
    expect(harness.formRouter.results, isEmpty);
  });

  testWidgets('заполнено — «Сохранить» отдаёт подачу', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await tester.enterText(find.byType(EditableText).first, '01062024');
    await tapText(tester, 'Сохранить подачу');

    expect(harness.formRouter.results, [
      SubmissionSaved(
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2024, 6),
          deliveredAt: DateTime(2024, 6),
          channel: SubmissionChannel.inPerson,
        ),
      ),
    ]);
  });

  testWidgets('«Изменить» — выбор документа, новый документ в карточке', (
    tester,
  ) async {
    harness.formRouter.nextDocument = CatalogFixture.koap;
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await tapText(tester, 'Изменить');

    expect(harness.formRouter.changeRequests, [CatalogFixture.calc.id]);
    expect(find.text(CatalogFixture.koap.title), findsOneWidget);
    expect(
      find.text(
        'Постановление об отказе в удовлетворении ходатайства (в рамках ФЗ-229)',
      ),
      findsOneWidget,
    );
  });

  testWidgets('«назад» в шапке — без сохранения', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      SubmissionFormArgs.create(CatalogFixture.calc),
    );

    await tester.tap(find.byIcon(AlgIcons.arrowBack));
    await tester.pump();

    expect(harness.formRouter.closeCalls, 1);
    expect(harness.formRouter.results, isEmpty);
  });

  group('правка', () {
    testWidgets('поля подачи заполнены, под кнопкой «Удалить подачу»', (
      tester,
    ) async {
      await harness.pumpSubmissionForm(tester, editArgs);

      expect(find.text('01.06.2024'), findsOneWidget);
      expect(find.text('20.06.2024'), findsOneWidget);
      expect(find.text('Удалить подачу'), findsOneWidget);
    });

    testWidgets('«Удалить» в подтверждении — итог «удалено»', (tester) async {
      await harness.pumpSubmissionForm(tester, editArgs);

      await tapText(tester, 'Удалить подачу');
      expect(find.text('Удалить подачу?'), findsOneWidget);
      expect(
        find.text(
          '«${CatalogFixture.calc.title}» пропадёт из списка. Если план уже '
          'построен, его нужно будет обновить.',
        ),
        findsOneWidget,
      );

      await tapText(tester, 'Удалить');

      expect(harness.formRouter.results, [const SubmissionDeleted()]);
    });

    testWidgets('«Отмена» — подача на месте', (tester) async {
      await harness.pumpSubmissionForm(tester, editArgs);

      await tapText(tester, 'Удалить подачу');
      await tapText(tester, 'Отмена');

      expect(find.text('Удалить подачу?'), findsNothing);
      expect(harness.formRouter.results, isEmpty);
    });

    testWidgets('документа нет в каталоге — id с пометкой', (tester) async {
      await harness.pumpSubmissionForm(
        tester,
        SubmissionFormArgs.edit(
          submission: Submission(
            templateId: 'req_removed',
            submittedAt: DateTime(2024, 6),
            channel: SubmissionChannel.inPerson,
          ),
          item: null,
        ),
      );

      expect(
        find.text('req_removed — документа нет в каталоге'),
        findsOneWidget,
      );
    });
  });
}
