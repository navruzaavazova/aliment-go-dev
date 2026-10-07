import 'dart:ui';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/usecases/render_document_use_case.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:documents/domain/usecases/save_fields_use_case.dart';
import 'package:documents/domain/usecases/share_document_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/document_fixture.dart';

class _MockCaseRepository extends Mock implements CaseRepository {}

class _MockDocumentRepository extends Mock implements DocumentRepository {}

class _MockFileSaveService extends Mock implements FileSaveService {}

class _MockShareFileService extends Mock implements ShareFileService {}

void main() {
  const caseId = DocumentFixture.caseId;
  final file = DocumentBytes(
    bytes: DocumentFixture.bytes,
    fileName: 'Арест.docx',
  );

  setUpAll(() => registerFallbackValue(const FactsPatch.empty()));

  test('SaveFieldsUseCase — вложенный merge-patch по путям', () async {
    final repository = _MockCaseRepository();
    when(
      () => repository.patchFacts(
        caseId: caseId,
        patch: any(named: 'patch'),
      ),
    ).thenAnswer((_) async => DocumentFixture.caseEntity());

    await SaveFieldsUseCase(caseRepository: repository)(
      const SaveFieldsParams(
        caseId: caseId,
        values: {'debtor_profile.known_property': 'Авто'},
      ),
    );

    verify(
      () => repository.patchFacts(
        caseId: caseId,
        patch: const FactsPatch({
          'debtor_profile': {'known_property': 'Авто'},
        }),
      ),
    ).called(1);
  });

  test('SaveFieldsParams и RenderDocumentParams — в логе только пути', () {
    const save = SaveFieldsParams(
      caseId: caseId,
      values: {'debtor_profile.known_property': 'Тайное'},
    );
    const render = RenderDocumentParams(
      caseId: caseId,
      templateId: 'req_open_enforcement',
      transientValues: {'creditor.snils': '123-456-789 01'},
    );

    expect(save.toString(), isNot(contains('Тайное')));
    expect(render.toString(), isNot(contains('123-456-789 01')));
    expect(render.toString(), contains('creditor.snils'));
    expect(file.toString(), isNot(contains('80')));
  });

  test('RenderDocumentUseCase — реквизиты только в transient_facts', () async {
    final repository = _MockDocumentRepository();
    when(
      () => repository.render(
        caseId: caseId,
        templateId: 'req_open_enforcement',
        transientFacts: any(named: 'transientFacts'),
      ),
    ).thenAnswer((_) async => RenderedDocumentMissingFields(const []));

    await RenderDocumentUseCase(documentRepository: repository)(
      const RenderDocumentParams(
        caseId: caseId,
        templateId: 'req_open_enforcement',
        transientValues: {'creditor.snils': '1'},
      ),
    );

    verify(
      () => repository.render(
        caseId: caseId,
        templateId: 'req_open_enforcement',
        transientFacts: const FactsPatch({
          'creditor': {'snils': '1'},
        }),
      ),
    ).called(1);
  });

  group('SaveDocumentUseCase', () {
    late _MockFileSaveService service;

    setUp(() => service = _MockFileSaveService());

    When<Future<FileSaveResult>> whenSave() => when(
      () => service.save(
        bytes: file.bytes,
        fileName: file.fileName,
        mimeType: MimeTypes.docx,
      ),
    );

    test('сохранено и отмена — как вернул диалог', () async {
      final useCase = SaveDocumentUseCase(fileSaveService: service);

      whenSave().thenAnswer((_) async => FileSaveResult.saved);
      expect(
        await useCase(file),
        const Result<AppFailure, FileSaveResult>.success(FileSaveResult.saved),
      );

      whenSave().thenAnswer((_) async => FileSaveResult.cancelled);
      expect(
        await useCase(file),
        const Result<AppFailure, FileSaveResult>.success(
          FileSaveResult.cancelled,
        ),
      );
    });

    test('сбой платформы — FileSaveFailure', () async {
      whenSave().thenThrow(const FileSaveFailure());

      expect(
        await SaveDocumentUseCase(fileSaveService: service)(file),
        const Result<AppFailure, FileSaveResult>.failure(FileSaveFailure()),
      );
    });
  });

  group('ShareDocumentUseCase', () {
    const origin = Rect.fromLTWH(16, 700, 150, 54);
    late _MockShareFileService service;

    setUp(() => service = _MockShareFileService());

    When<Future<void>> whenShare() => when(
      () => service.share(
        bytes: file.bytes,
        fileName: file.fileName,
        origin: origin,
      ),
    );

    test('байты, имя и якорь — в сервис', () async {
      whenShare().thenAnswer((_) async {});

      await ShareDocumentUseCase(shareFileService: service)(
        ShareDocumentParams(file: file, origin: origin),
      );

      verify(
        () => service.share(
          bytes: file.bytes,
          fileName: file.fileName,
          origin: origin,
        ),
      ).called(1);
    });

    test('сбой — ShareFailure', () async {
      whenShare().thenThrow(const ShareFailure());

      expect(
        await ShareDocumentUseCase(shareFileService: service)(
          ShareDocumentParams(file: file, origin: origin),
        ),
        const Result<AppFailure, void>.failure(ShareFailure()),
      );
    });
  });
}
