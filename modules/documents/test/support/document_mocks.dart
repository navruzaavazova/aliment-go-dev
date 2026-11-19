import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/services/document_links.dart';
import 'package:documents/domain/usecases/fetch_document_file_use_case.dart';
import 'package:documents/domain/usecases/load_document_use_case.dart';
import 'package:documents/domain/usecases/render_document_use_case.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:documents/domain/usecases/save_fields_use_case.dart';
import 'package:documents/domain/usecases/share_document_use_case.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'document_fixture.dart';

class MockLoadDocumentUseCase extends Mock implements LoadDocumentUseCase {}

class MockSaveFieldsUseCase extends Mock implements SaveFieldsUseCase {}

class MockRenderDocumentUseCase extends Mock implements RenderDocumentUseCase {}

class MockFetchDocumentFileUseCase extends Mock
    implements FetchDocumentFileUseCase {}

class MockSaveDocumentUseCase extends Mock implements SaveDocumentUseCase {}

class MockShareDocumentUseCase extends Mock implements ShareDocumentUseCase {}

class MockShareFileService extends Mock implements ShareFileService {}

class MockLogger extends Mock implements Logger {}

class MockDocumentLinks extends Mock implements DocumentLinks {}

/// Все зависимости блока S9 моками; по умолчанию сервис файлов молчит.
class DocumentMocks {
  DocumentMocks() {
    when(shareFiles.purge).thenAnswer((_) async {});
    when(shareFiles.delete).thenAnswer((_) async {});
    when(() => links.openRegionSite(any())).thenAnswer((_) async {});
  }

  static void registerFallbacks() {
    registerFallbackValue(DocumentFixture.arrestTarget);
    registerFallbackValue(Uri.https('r54.fssp.gov.ru'));
    registerFallbackValue(
      const SaveFieldsParams(caseId: DocumentFixture.caseId, values: {}),
    );
    registerFallbackValue(
      const RenderDocumentParams(
        caseId: DocumentFixture.caseId,
        templateId: '',
      ),
    );
    registerFallbackValue(DocumentFixture.file);
    registerFallbackValue(
      DocumentBytes(bytes: DocumentFixture.bytes, fileName: ''),
    );
    registerFallbackValue(
      SaveDocumentParams(
        caseId: DocumentFixture.caseId,
        templateId: '',
        file: DocumentBytes(bytes: DocumentFixture.bytes, fileName: ''),
      ),
    );
    registerFallbackValue(
      ShareDocumentParams(
        caseId: DocumentFixture.caseId,
        templateId: '',
        file: DocumentBytes(bytes: DocumentFixture.bytes, fileName: ''),
      ),
    );
  }

  final MockLoadDocumentUseCase loadDocument = MockLoadDocumentUseCase();
  final MockSaveFieldsUseCase saveFields = MockSaveFieldsUseCase();
  final MockRenderDocumentUseCase renderDocument = MockRenderDocumentUseCase();
  final MockFetchDocumentFileUseCase fetchFile = MockFetchDocumentFileUseCase();
  final MockSaveDocumentUseCase saveDocument = MockSaveDocumentUseCase();
  final MockShareDocumentUseCase shareDocument = MockShareDocumentUseCase();
  final MockShareFileService shareFiles = MockShareFileService();
  final MockLogger logger = MockLogger();
  final MockDocumentLinks links = MockDocumentLinks();

  DocumentBloc bloc([DocumentTarget target = DocumentFixture.arrestTarget]) =>
      DocumentBloc(
        target: target,
        loadDocument: loadDocument,
        saveFields: saveFields,
        renderDocument: renderDocument,
        fetchFile: fetchFile,
        saveDocument: saveDocument,
        shareDocument: shareDocument,
        shareFiles: shareFiles,
        logger: logger,
      );

  /// Открытие отвечает [outcome]; ответ создаётся на вызове.
  void whenLoaded(DocumentOutcome outcome) =>
      when(() => loadDocument(any()))
          .thenAnswer((_) async => Result.success(outcome));

  void whenLoadFails(AppFailure failure) =>
      when(() => loadDocument(any()))
          .thenAnswer((_) async => Result.failure(failure));
}
