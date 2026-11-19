import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/domain/entities/download_bundle.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';

import '../support/download_fixture.dart';

class _MockDocumentRepository extends Mock implements DocumentRepository {}

class _MockFileSaveService extends Mock implements FileSaveService {}

class _MockLogger extends Mock implements Logger {}

class _MockReporter extends Mock implements PreparedDocumentsReporter {}

void main() {
  const caseId = 'case-1';
  const archiveName = 'Документы по алиментам 19.09.2026.zip';

  late _MockDocumentRepository repository;
  late _MockFileSaveService saveService;
  late _MockReporter reporter;
  late DownloadPlanDocumentsUseCase useCase;

  final a = DownloadFixture.doc('a', title: 'Жалоба');
  final b = DownloadFixture.doc('b', title: 'Заявление');
  final c = DownloadFixture.doc('c', title: 'Иск');

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(
      FileLink(url: '', expiresAt: DateTime.utc(2026), fileName: ''),
    );
  });

  setUp(() {
    repository = _MockDocumentRepository();
    saveService = _MockFileSaveService();
    reporter = _MockReporter();
    useCase = DownloadPlanDocumentsUseCase(
      documentRepository: repository,
      zipService: const ZipService(),
      fileSaveService: saveService,
      reporter: reporter,
      logger: _MockLogger(),
    );
    when(
      () => saveService.save(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenAnswer((_) async => FileSaveResult.saved);
  });

  FileLink link(String id) => FileLink(
    url: 'https://files.test/$id.docx',
    expiresAt: DateTime.utc(2026, 9, 29),
    fileName: '$id.docx',
  );

  void ready(PlanDocumentItem doc) {
    when(() => repository.render(caseId: caseId, templateId: doc.templateId))
        .thenAnswer(
          (_) async => RenderedDocumentReady(
            documentId: doc.templateId,
            file: link(doc.templateId),
          ),
        );
    when(() => repository.download(link(doc.templateId)))
        .thenAnswer((_) async => Uint8List.fromList(doc.templateId.codeUnits));
  }

  void renderFails(PlanDocumentItem doc, AppFailure failure) =>
      when(() => repository.render(caseId: caseId, templateId: doc.templateId))
          .thenAnswer((_) async => throw failure);

  Future<DownloadAllOutcome> run(
    List<PlanDocumentItem> documents, {
    bool Function()? isCancelled,
  }) async {
    final result = await useCase(
      DownloadPlanDocumentsParams(
        caseId: caseId,
        documents: documents,
        archiveName: archiveName,
        entryName: DownloadBundle.entryName,
        isCancelled: isCancelled ?? () => false,
      ),
    );

    return result.fold(onSuccess: (o) => o, onFailure: (f) => fail('$f'));
  }

  Archive savedArchive() {
    final captured = verify(
      () => saveService.save(
        bytes: captureAny(named: 'bytes'),
        fileName: archiveName,
        mimeType: 'application/zip',
      ),
    ).captured;

    return ZipDecoder().decodeBytes(captured.single as Uint8List);
  }

  void verifyReported(List<String> templateIds) => verify(
    () => reporter.report(
      caseId: caseId,
      templateIds: templateIds,
      action: PreparedDocumentsAction.download,
    ),
  ).called(1);

  test('все собрались — один zip, имена и порядок плана', () async {
    [a, b, c].forEach(ready);

    expect(await run([a, b, c]), const DownloadAllDone(3));
    final archive = savedArchive();
    expect(archive.files.map((f) => f.name), [
      '01 Жалоба.docx',
      '02 Заявление.docx',
      '03 Иск.docx',
    ]);
    expect(String.fromCharCodes(archive.files.first.content), 'a');
    verifyReported(['a', 'b', 'c']);
  });

  test('рендер последовательный — второй после скачивания первого', () async {
    [a, b].forEach(ready);

    await run([a, b]);

    verifyInOrder([
      () => repository.render(caseId: caseId, templateId: 'a'),
      () => repository.download(link('a')),
      () => repository.render(caseId: caseId, templateId: 'b'),
      () => repository.download(link('b')),
    ]);
  });

  test('один документ — всё равно zip', () async {
    ready(a);

    expect(await run([a]), const DownloadAllDone(1));
    expect(savedArchive().files, hasLength(1));
  });

  test('часть упала — остальные в архиве, номера не сдвигаются', () async {
    ready(a);
    renderFails(b, const NoConnectionFailure());
    ready(c);

    expect(
      await run([a, b, c]),
      DownloadAllPartial(saved: 2, attempted: 3, firstFailed: b),
    );
    expect(savedArchive().files.map((f) => f.name), [
      '01 Жалоба.docx',
      '03 Иск.docx',
    ]);
    verifyReported(['a', 'c']);
  });

  test('missing_fields от рендера и сбой скачивания — не собрались', () async {
    when(() => repository.render(caseId: caseId, templateId: 'a'))
        .thenAnswer((_) async => RenderedDocumentMissingFields(const []));
    ready(b);
    when(
      () => repository.download(link('b')),
    ).thenAnswer((_) async => throw const UnauthorizedFailure(statusCode: 403));
    ready(c);

    expect(
      await run([a, b, c]),
      DownloadAllPartial(saved: 1, attempted: 3, firstFailed: a),
    );
    verifyReported(['c']);
  });

  test('не собралось ничего — Failed, диалога нет', () async {
    renderFails(a, const NoConnectionFailure());
    renderFails(b, const TemplateUnavailableFailure());

    expect(await run([a, b]), const DownloadAllFailed());
    verifyZeroInteractions(reporter);
    verifyNever(
      () => saveService.save(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: any(named: 'mimeType'),
      ),
    );
  });

  test('архив не сохранился — Failed', () async {
    ready(a);
    when(
      () => saveService.save(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenAnswer((_) async => throw const FileSaveFailure());

    expect(await run([a]), const DownloadAllFailed());
    verifyZeroInteractions(reporter);
  });

  test('«Сохранить» закрыт — Cancelled', () async {
    ready(a);
    when(
      () => saveService.save(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenAnswer((_) async => FileSaveResult.cancelled);

    expect(await run([a]), const DownloadAllCancelled());
    verifyZeroInteractions(reporter);
  });

  test('экран закрыт посередине — Cancelled, дальше не рендерим', () async {
    [a, b].forEach(ready);
    var closed = false;
    when(() => repository.download(link('a'))).thenAnswer((_) async {
      closed = true;

      return Uint8List(1);
    });

    expect(
      await run([a, b], isCancelled: () => closed),
      const DownloadAllCancelled(),
    );
    verifyZeroInteractions(reporter);
    verifyNever(() => repository.render(caseId: caseId, templateId: 'b'));
    verifyNever(
      () => saveService.save(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: any(named: 'mimeType'),
      ),
    );
  });
}
