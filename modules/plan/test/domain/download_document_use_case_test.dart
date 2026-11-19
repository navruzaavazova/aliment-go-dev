import 'dart:typed_data';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';

class _MockDocumentRepository extends Mock implements DocumentRepository {}

class _MockFileSaveService extends Mock implements FileSaveService {}

class _MockReporter extends Mock implements PreparedDocumentsReporter {}

void main() {
  const caseId = 'case-1';
  const templateId = 'complaint_osp_head';
  final file = FileLink(
    url: 'https://files.test/a.docx',
    expiresAt: DateTime.utc(2026, 9, 29),
    fileName: 'Жалоба начальнику ОСП.docx',
  );
  final bytes = Uint8List.fromList([1, 2, 3]);

  late _MockDocumentRepository repository;
  late _MockFileSaveService saveService;
  late _MockReporter reporter;
  late DownloadDocumentUseCase useCase;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(file);
  });

  setUp(() {
    repository = _MockDocumentRepository();
    saveService = _MockFileSaveService();
    reporter = _MockReporter();
    useCase = DownloadDocumentUseCase(
      documentRepository: repository,
      fileSaveService: saveService,
      reporter: reporter,
    );
  });

  void whenReady() {
    when(() => repository.render(caseId: caseId, templateId: templateId))
        .thenAnswer(
          (_) async => RenderedDocumentReady(documentId: 'doc-1', file: file),
        );
    when(() => repository.download(file)).thenAnswer((_) async => bytes);
  }

  When<Future<FileSaveResult>> whenSave() => when(
    () => saveService.save(
      bytes: any(named: 'bytes'),
      fileName: any(named: 'fileName'),
      mimeType: any(named: 'mimeType'),
    ),
  );

  Future<Result<AppFailure, DocumentDownloadOutcome>> run({
    bool cancelled = false,
  }) async => useCase(
    DownloadDocumentParams(
      caseId: caseId,
      templateId: templateId,
      isCancelled: () => cancelled,
    ),
  );

  DocumentDownloadOutcome success(
    Result<AppFailure, DocumentDownloadOutcome> result,
  ) => result.fold(onSuccess: (o) => o, onFailure: (f) => fail('$f'));

  test('ready — .docx в «Сохранить» с именем из ссылки', () async {
    whenReady();
    whenSave().thenAnswer((_) async => FileSaveResult.saved);

    expect(success(await run()), DocumentDownloadOutcome.saved);
    verify(
      () => saveService.save(
        bytes: bytes,
        fileName: 'Жалоба начальнику ОСП.docx',
        mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      ),
    ).called(1);
    verify(
      () => reporter.report(
        caseId: caseId,
        templateIds: [templateId],
        action: PreparedDocumentsAction.download,
      ),
    ).called(1);
  });

  test('missing_fields — без скачивания и диалога', () async {
    when(() => repository.render(caseId: caseId, templateId: templateId))
        .thenAnswer((_) async => RenderedDocumentMissingFields(const []));

    expect(success(await run()), DocumentDownloadOutcome.missingFields);
    verifyNever(() => repository.download(any()));
    verifyZeroInteractions(reporter);
  });

  test('«Сохранить» закрыт — cancelled', () async {
    whenReady();
    whenSave().thenAnswer((_) async => FileSaveResult.cancelled);

    expect(success(await run()), DocumentDownloadOutcome.cancelled);
    verifyZeroInteractions(reporter);
  });

  test('экран закрыт до диалога — cancelled, диалога нет', () async {
    whenReady();

    expect(
      success(await run(cancelled: true)),
      DocumentDownloadOutcome.cancelled,
    );
    verifyZeroInteractions(saveService);
    verifyZeroInteractions(reporter);
  });

  test('сбой сети — AppFailure в Result', () async {
    when(() => repository.render(caseId: caseId, templateId: templateId))
        .thenAnswer((_) async => throw const NoConnectionFailure());

    final result = await run();

    expect(
      result.fold(onSuccess: (o) => o, onFailure: (f) => f),
      isA<NoConnectionFailure>(),
    );
    verifyZeroInteractions(reporter);
  });

  test('сбой «Сохранить» — без события', () async {
    whenReady();
    whenSave().thenAnswer((_) async => throw const FileSaveFailure());

    final result = await run();

    expect(
      result.fold(onSuccess: (o) => o, onFailure: (f) => f),
      isA<FileSaveFailure>(),
    );
    verifyZeroInteractions(reporter);
  });
}
