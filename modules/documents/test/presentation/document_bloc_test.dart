import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/field_problem.dart';
import 'package:documents/domain/usecases/render_document_use_case.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:documents/domain/usecases/save_fields_use_case.dart';
import 'package:documents/domain/usecases/share_document_use_case.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/document_fixture.dart';
import '../support/document_mocks.dart';

void main() {
  late DocumentMocks mocks;

  const property = 'debtor_profile.known_property';
  const employer = 'debtor_profile.employer_name';
  final ready = RenderedDocumentReady(
    documentId: DocumentFixture.documentId,
    file: DocumentFixture.link,
  );

  setUpAll(DocumentMocks.registerFallbacks);
  setUp(() => mocks = DocumentMocks());

  /// Дать отработать цепочке await в обработчиках.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<DocumentBloc> opened(
    DocumentOutcome outcome, {
    DocumentTargetKind kind = DocumentTargetKind.arrest,
  }) async {
    mocks.whenLoaded(outcome);
    final bloc = mocks.bloc(
      kind == DocumentTargetKind.arrest
          ? DocumentFixture.arrestTarget
          : DocumentFixture.piiTarget,
    )..add(const DocumentRequested());
    addTearDown(bloc.close);
    await settle();

    return bloc;
  }

  Future<DocumentBloc> arrestFill() => opened(
    const DocumentNeedsFields(
      DocumentFixture.passport,
      fields: DocumentFixture.arrestFields,
      item: DocumentFixture.item,
      caseTitle: DocumentFixture.caseTitle,
    ),
  );

  void whenSaved() =>
      when(() => mocks.saveFields(any()))
          .thenAnswer((_) async => const Result.success(null));

  void whenRendered(RenderedDocument document) =>
      when(() => mocks.renderDocument(any()))
          .thenAnswer((_) async => Result.success(document));

  void whenRenderFails(AppFailure failure) =>
      when(() => mocks.renderDocument(any()))
          .thenAnswer((_) async => Result.failure(failure));

  group('открытие', () {
    test(
      'шаблона нет — S9-wait; временные файлы прошлого раза стёрты',
      () async {
        final bloc = await opened(
          const DocumentWaiting(
            DocumentFixture.waitPassport,
            item: DocumentFixture.item,
            caseTitle: DocumentFixture.caseTitle,
          ),
        );

        expect(bloc.state.phase, DocumentPhase.wait);
        expect(bloc.state.passport, DocumentFixture.waitPassport);
        verify(mocks.shareFiles.purge).called(1);
      },
    );

    test('поля — дозаполнение, кнопка выключена, N обязательных', () async {
      final bloc = await arrestFill();

      expect(bloc.state.phase, DocumentPhase.fill);
      expect(bloc.state.fields, DocumentFixture.arrestFields);
      expect(bloc.state.missingCount, 1);
      expect(bloc.state.canBuild, isFalse);
      expect(bloc.state.isPii, isFalse);
    });

    test(
      'жалоба: сайт региона в состоянии, новые обстоятельства — не S9-pii',
      () async {
        final bloc = await opened(
          DocumentNeedsFields(
            DocumentFixture.complaintPassport,
            fields: DocumentFixture.complaintFields,
            item: DocumentFixture.item,
            caseTitle: DocumentFixture.caseTitle,
            regionSite: DocumentFixture.regionSite,
          ),
        );

        expect(bloc.state.regionSite, DocumentFixture.regionSite);
        expect(bloc.state.isPii, isFalse);
        expect(bloc.state.missingCount, 2);

        // Правка поля сайт не теряет.
        bloc.add(
          const DocumentFieldChanged(
            field: 'complaint.new_circumstances',
            text: 'Сменил работу',
          ),
        );
        await settle();
        expect(bloc.state.regionSite, DocumentFixture.regionSite);
        // Сайт обнуляется явно: дело без региона не наследует старый (ревью).
        expect(bloc.state.copyWith(regionSite: () => null).regionSite, isNull);
        expect(bloc.state.copyWith().regionSite, DocumentFixture.regionSite);
      },
    );

    test('собран — S9-ready с файлом', () async {
      final bloc = await opened(
        DocumentRendered(
          DocumentFixture.passport,
          file: DocumentFixture.file,
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
        ),
      );

      expect(bloc.state.phase, DocumentPhase.ready);
      expect(bloc.state.file, DocumentFixture.file);
    });

    test('нет сети — ошибка с повтором; повтор открывает', () async {
      mocks.whenLoadFails(const NoConnectionFailure());
      final bloc = mocks.bloc()..add(const DocumentRequested());
      addTearDown(bloc.close);
      await settle();

      expect(bloc.state.phase, DocumentPhase.loadError);
      expect(bloc.state.canRetry, isTrue);

      mocks.whenLoaded(
        const DocumentWaiting(
          DocumentFixture.waitPassport,
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
        ),
      );
      bloc.add(const DocumentRequested());
      await settle();

      expect(bloc.state.phase, DocumentPhase.wait);
    });

    test('404 дела или шаблона — ошибка без повтора', () async {
      for (final failure in <AppFailure>[
        const CaseNotFoundFailure(),
        const TemplateNotFoundFailure(),
      ]) {
        mocks.whenLoadFails(failure);
        final bloc = mocks.bloc()..add(const DocumentRequested());
        await settle();

        expect(bloc.state.phase, DocumentPhase.loadError);
        expect(bloc.state.canRetry, isFalse);
        await bloc.close();
      }
    });

    test('401 — экран не трогаем: сессию разбирает интерцептор', () async {
      mocks.whenLoadFails(const UnauthorizedFailure(statusCode: 401));
      final bloc = mocks.bloc()..add(const DocumentRequested());
      addTearDown(bloc.close);
      await settle();

      expect(bloc.state.phase, DocumentPhase.loading);
    });
  });

  group('дозаполнение', () {
    test('правка поля — текст в состоянии, ошибка поля снята', () async {
      final bloc = await arrestFill();
      bloc.add(const DocumentBuildTapped());
      await settle();
      bloc.add(const DocumentFieldChanged(field: property, text: 'Авто'));
      await settle();

      expect(bloc.state.texts, {property: 'Авто'});
      expect(bloc.state.problems, isEmpty);
      expect(bloc.state.canBuild, isTrue);
    });

    test(
      'пустое обязательное по «Сформировать» — ошибка, запросов нет',
      () async {
        final bloc = await arrestFill();
        bloc.add(const DocumentBuildTapped());
        await settle();

        expect(bloc.state.problems, {property: const FieldEmpty()});
        expect(bloc.state.phase, DocumentPhase.fill);
        verifyNever(() => mocks.saveFields(any()));
        verifyNever(() => mocks.renderDocument(any()));
      },
    );

    test('сборка: обычные поля — PATCH, затем рендер; S9-ready', () async {
      whenSaved();
      whenRendered(ready);
      final bloc = await arrestFill();
      final states = <DocumentPhase>[];
      final sub = bloc.stream.listen((state) => states.add(state.phase));
      addTearDown(sub.cancel);

      bloc
        ..add(const DocumentFieldChanged(field: property, text: ' Авто '))
        ..add(const DocumentFieldChanged(field: employer, text: ''))
        ..add(const DocumentBuildTapped());
      await settle();

      expect(states, contains(DocumentPhase.building));
      expect(bloc.state.phase, DocumentPhase.ready);
      expect(bloc.state.file, DocumentFixture.file);
      expect(bloc.state.changed, isTrue);
      verify(
        () => mocks.saveFields(
          const SaveFieldsParams(
            caseId: DocumentFixture.caseId,
            values: {property: 'Авто'},
          ),
        ),
      ).called(1);
      verify(
        () => mocks.renderDocument(
          const RenderDocumentParams(
            caseId: DocumentFixture.caseId,
            templateId: 'pet_arrest_accounts_property',
          ),
        ),
      ).called(1);
    });

    test('реквизиты — только в transient_facts, PATCH нет (S9-pii)', () async {
      whenRendered(ready);
      final bloc = await opened(
        const DocumentNeedsFields(
          DocumentFixture.passport,
          fields: DocumentFixture.piiFields,
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
        ),
        kind: DocumentTargetKind.pii,
      );
      expect(bloc.state.isPii, isTrue);
      expect(bloc.state.missingCount, 4);

      bloc
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.passport',
            text: '45 12 345678',
          ),
        )
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.passport_issued_at',
            text: '12.03.2020',
          ),
        )
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.snils',
            text: '123-456-789 01',
          ),
        )
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.bank.account',
            text: '40817810000000000001',
          ),
        )
        ..add(const DocumentBuildTapped());
      await settle();

      verifyNever(() => mocks.saveFields(any()));
      verify(
        () => mocks.renderDocument(
          const RenderDocumentParams(
            caseId: DocumentFixture.caseId,
            templateId: 'req_open_enforcement',
            transientValues: {
              'creditor.passport': '45 12 345678',
              'creditor.passport_issued_at': '2020-03-12',
              'creditor.snils': '123-456-789 01',
              'creditor.bank.account': '40817810000000000001',
            },
          ),
        ),
      ).called(1);
      expect(bloc.state.phase, DocumentPhase.ready);
    });

    test(
      'поля не сохранились: дело завершили (409) — тост, перечитать',
      () async {
        when(
          () => mocks.saveFields(any()),
        ).thenAnswer((_) async => const Result.failure(CaseArchivedFailure()));
        final bloc = await arrestFill();
        clearInteractions(mocks.loadDocument);
        mocks.whenLoaded(
          const DocumentNeedsFields(
            DocumentFixture.passport,
            fields: DocumentFixture.arrestFields,
            item: DocumentFixture.item,
            caseTitle: DocumentFixture.caseTitle,
            isArchived: true,
          ),
        );
        final commands = <DocumentCommand>[];
        final sub = bloc.uiCommandsStream.listen(commands.add);
        addTearDown(sub.cancel);

        bloc
          ..add(const DocumentFieldChanged(field: property, text: 'Авто'))
          ..add(const DocumentBuildTapped());
        await settle();

        expect(commands.first, isA<DocumentCaseArchivedToast>());
        verify(() => mocks.loadDocument(any())).called(1);
        expect(bloc.state.changed, isTrue);
        expect(bloc.state.isReadOnly, isTrue);
      },
    );

    test('завершённое дело — «Собрать» без PATCH, только рендер', () async {
      whenRendered(ready);
      final bloc = await opened(
        const DocumentNeedsFields(
          DocumentFixture.passport,
          fields: [DocumentFixture.employer, ...DocumentFixture.piiFields],
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
          isArchived: true,
        ),
        kind: DocumentTargetKind.pii,
      );

      bloc
        ..add(const DocumentFieldChanged(field: employer, text: 'ООО'))
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.passport',
            text: '45 12 345678',
          ),
        )
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.passport_issued_at',
            text: '12.03.2020',
          ),
        )
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.snils',
            text: '123-456-789 01',
          ),
        )
        ..add(
          const DocumentFieldChanged(
            field: 'creditor.bank.account',
            text: '40817810000000000001',
          ),
        )
        ..add(const DocumentBuildTapped());
      await settle();

      verifyNever(() => mocks.saveFields(any()));
      verify(() => mocks.renderDocument(any())).called(1);
    });

    test('стало только для чтения — ввод в поля дела стёрт', () async {
      final bloc = await arrestFill();
      final commands = <DocumentCommand>[];
      final sub = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(sub.cancel);
      bloc.add(const DocumentFieldChanged(field: employer, text: 'ООО'));
      await settle();

      mocks.whenLoaded(
        const DocumentNeedsFields(
          DocumentFixture.passport,
          fields: DocumentFixture.arrestFields,
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
          isArchived: true,
        ),
      );
      bloc.add(const DocumentRequested());
      await settle();

      expect(bloc.state.isReadOnly, isTrue);
      expect(bloc.state.texts, isEmpty);
      expect(commands.whereType<DocumentFieldsResetCommand>().single.fields, {
        employer,
      });
    });

    test('рендер упал — тост, поля целы; повтор не шлёт PATCH', () async {
      whenSaved();
      whenRenderFails(const NoConnectionFailure());
      final bloc = await arrestFill();
      final commands = <DocumentCommand>[];
      final sub = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(sub.cancel);

      bloc
        ..add(const DocumentFieldChanged(field: property, text: 'Авто'))
        ..add(const DocumentBuildTapped());
      await settle();

      expect(bloc.state.phase, DocumentPhase.fill);
      expect(bloc.state.texts, {property: 'Авто'});
      expect(bloc.state.changed, isTrue);
      expect(commands, [isA<DocumentBuildFailedToast>()]);

      whenRendered(ready);
      bloc.add(const DocumentBuildTapped());
      await settle();

      verify(() => mocks.saveFields(any())).called(1);
      verify(() => mocks.renderDocument(any())).called(2);
      expect(bloc.state.phase, DocumentPhase.ready);
    });

    test('422 от PATCH — тексты бэкенда у полей, без тоста', () async {
      when(() => mocks.saveFields(any())).thenAnswer(
        (_) async => Result.failure(
          FieldValidationFailure(
            fields: const [property, employer],
            fieldMessages: const {property: 'Опишите имущество словами'},
          ),
        ),
      );
      final bloc = await arrestFill();
      final commands = <DocumentCommand>[];
      final sub = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(sub.cancel);

      bloc
        ..add(const DocumentFieldChanged(field: property, text: '0000'))
        ..add(const DocumentBuildTapped());
      await settle();

      expect(bloc.state.phase, DocumentPhase.fill);
      expect(bloc.state.problems, {
        property: const FieldRejected('Опишите имущество словами'),
        employer: const FieldRejected(null),
      });
      expect(commands, isEmpty);
      verifyNever(() => mocks.renderDocument(any()));
    });

    test('409 рендера — S9-wait: каталог устарел', () async {
      whenSaved();
      whenRenderFails(const TemplateUnavailableFailure());
      final bloc = await arrestFill();

      bloc
        ..add(const DocumentFieldChanged(field: property, text: 'Авто'))
        ..add(const DocumentBuildTapped());
      await settle();

      expect(bloc.state.phase, DocumentPhase.wait);
    });

    test('рендер всё ещё просит поля — новый список, дозаполнение', () async {
      whenSaved();
      whenRendered(
        RenderedDocumentMissingFields(const [DocumentFixture.snils]),
      );
      final bloc = await arrestFill();

      bloc
        ..add(const DocumentFieldChanged(field: property, text: 'Авто'))
        ..add(const DocumentBuildTapped());
      await settle();

      expect(bloc.state.phase, DocumentPhase.fill);
      expect(bloc.state.fields, const [DocumentFixture.snils]);
    });

    test('правка в S9-ready — снова дозаполнение, файла нет', () async {
      whenSaved();
      whenRendered(ready);
      final bloc = await arrestFill();
      bloc
        ..add(const DocumentFieldChanged(field: property, text: 'Авто'))
        ..add(const DocumentBuildTapped());
      await settle();
      expect(bloc.state.phase, DocumentPhase.ready);

      bloc.add(const DocumentFieldChanged(field: property, text: 'Дача'));
      await settle();

      expect(bloc.state.phase, DocumentPhase.fill);
      expect(bloc.state.file, isNull);
      expect(bloc.state.bytes, isNull);
    });

    test('уход во время сборки — результат отброшен, файл удалён', () async {
      final pending = Completer<Result<AppFailure, RenderedDocument>>();
      when(() => mocks.renderDocument(any())).thenAnswer((_) => pending.future);
      final bloc = await opened(
        const DocumentNeedsFields(
          DocumentFixture.passport,
          fields: DocumentFixture.piiFields,
          item: DocumentFixture.item,
          caseTitle: DocumentFixture.caseTitle,
        ),
        kind: DocumentTargetKind.pii,
      );
      for (final field in DocumentFixture.piiFields) {
        bloc.add(
          DocumentFieldChanged(
            field: field.field,
            text: field.kind == MissingFieldKind.date ? '12.03.2020' : '1',
          ),
        );
      }
      bloc.add(const DocumentBuildTapped());
      await settle();
      expect(bloc.state.phase, DocumentPhase.building);

      await bloc.close();
      pending.complete(Result.success(ready));
      await settle();

      expect(bloc.state.phase, DocumentPhase.building);
      verify(mocks.shareFiles.delete).called(1);
    });
  });

  group('скачать и поделиться', () {
    final bytes = DocumentBytes(
      bytes: DocumentFixture.bytes,
      fileName: DocumentFixture.link.fileName,
    );

    Future<DocumentBloc> readyBloc() => opened(
      DocumentRendered(
        DocumentFixture.passport,
        file: DocumentFixture.file,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );

    void whenFetched() =>
        when(() => mocks.fetchFile(DocumentFixture.file))
            .thenAnswer((_) async => Result.success(DocumentFixture.bytes));

    test(
      'один файл: качается раз, «Скачать» и «Поделиться» — те же байты',
      () async {
        whenFetched();
        when(
          () => mocks.saveDocument(any()),
        ).thenAnswer((_) async => const Result.success(FileSaveResult.saved));
        when(() => mocks.shareDocument(any()))
            .thenAnswer((_) async => const Result.success(null));
        final bloc = await readyBloc();

        bloc.add(const DocumentDownloadTapped());
        await settle();
        bloc.add(const DocumentDownloadTapped());
        await settle();
        bloc.add(const DocumentShareTapped());
        await settle();

        verify(() => mocks.fetchFile(DocumentFixture.file)).called(1);
        final target = DocumentFixture.arrestTarget;
        verify(
          () => mocks.saveDocument(
            SaveDocumentParams(
              caseId: target.caseId,
              templateId: target.templateId,
              file: bytes,
            ),
          ),
        ).called(2);
        verify(
          () => mocks.shareDocument(
            ShareDocumentParams(
              caseId: target.caseId,
              templateId: target.templateId,
              file: bytes,
            ),
          ),
        ).called(1);
        verifyNever(() => mocks.renderDocument(any()));
        expect(bloc.state.bytes, bytes);
        expect(bloc.state.fileAction, isNull);
      },
    );

    test('не скачалось — тост с повтором того же действия', () async {
      when(() => mocks.fetchFile(DocumentFixture.file))
          .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
      final bloc = await readyBloc();
      final commands = <DocumentCommand>[];
      final sub = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(sub.cancel);

      bloc.add(const DocumentShareTapped());
      await settle();

      expect(commands, [
        isA<DocumentFileFailedToast>().having(
          (toast) => toast.retry,
          'retry',
          DocumentFileAction.share,
        ),
      ]);
      expect(bloc.state.fileAction, isNull);
      expect(bloc.state.bytes, isNull);
    });

    test('«Сохранить» не открылся — тост; отмена — без тоста', () async {
      whenFetched();
      final bloc = await readyBloc();
      final commands = <DocumentCommand>[];
      final sub = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(sub.cancel);

      when(
        () => mocks.saveDocument(any()),
      ).thenAnswer((_) async => const Result.success(FileSaveResult.cancelled));
      bloc.add(const DocumentDownloadTapped());
      await settle();
      expect(commands, isEmpty);

      when(() => mocks.saveDocument(any()))
          .thenAnswer((_) async => const Result.failure(FileSaveFailure()));
      bloc.add(const DocumentDownloadTapped());
      await settle();

      expect(commands, [isA<DocumentFileFailedToast>()]);
      expect(bloc.state.bytes, bytes);
    });
  });

  group('назад', () {
    test('команда с флагом изменений; во время сборки — нет', () async {
      final pending = Completer<Result<AppFailure, void>>();
      when(() => mocks.saveFields(any())).thenAnswer((_) => pending.future);
      final bloc = await arrestFill();
      final commands = <DocumentCommand>[];
      final sub = bloc.uiCommandsStream.listen(commands.add);
      addTearDown(sub.cancel);

      bloc.add(const DocumentBackTapped());
      await settle();
      bloc
        ..add(const DocumentFieldChanged(field: property, text: 'Авто'))
        ..add(const DocumentBuildTapped());
      await settle();
      bloc.add(const DocumentBackTapped());
      await settle();

      expect(commands, [
        isA<DocumentCloseCommand>().having(
          (command) => command.changed,
          'changed',
          isFalse,
        ),
      ]);

      whenRendered(ready);
      pending.complete(const Result.success(null));
      await settle();
      bloc.add(const DocumentBackTapped());
      await settle();

      expect(
        commands.last,
        isA<DocumentCloseCommand>().having(
          (command) => command.changed,
          'changed',
          isTrue,
        ),
      );
    });
  });

  test('toString состояния и события — без значений полей (D61)', () async {
    final bloc = await opened(
      const DocumentNeedsFields(
        DocumentFixture.passport,
        fields: DocumentFixture.piiFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
      kind: DocumentTargetKind.pii,
    );
    const event = DocumentFieldChanged(
      field: 'creditor.snils',
      text: '123-456-789 01',
    );
    bloc.add(event);
    await settle();

    expect(bloc.state.toString(), isNot(contains('123-456-789 01')));
    expect(event.toString(), isNot(contains('123-456-789 01')));
  });
}

enum DocumentTargetKind { arrest, pii }
