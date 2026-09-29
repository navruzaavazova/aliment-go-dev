import 'dart:typed_data';

import 'package:case_data/data/data_source/documents_remote_data_source.dart';
import 'package:case_data/data/dto/document_response.dart';
import 'package:case_data/data/repository/document_repository_impl.dart';
import 'package:case_data/domain/entities/rendered_document.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/template_not_found_failure.dart';
import 'package:case_data/domain/failures/template_unavailable_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRemoteDataSource extends Mock implements DocumentsRemoteDataSource {}

class _MockFileDownloader extends Mock implements FileDownloader {}

void main() {
  late _MockRemoteDataSource remote;
  late _MockFileDownloader downloader;
  late DocumentRepositoryImpl repository;

  const caseId = 'case-1';
  const templateId = 'complaint_osp_inaction';
  final expiresAt = DateTime.utc(2026, 9, 29, 10, 15);

  setUp(() {
    remote = _MockRemoteDataSource();
    downloader = _MockFileDownloader();
    repository = DocumentRepositoryImpl(
      remoteDataSource: remote,
      fileDownloader: downloader,
    );
  });

  When<Future<DocumentResponse>> whenRender() => when(
    () => remote.render(caseId: caseId, templateId: templateId),
  );

  Future<RenderedDocument> render() =>
      repository.render(caseId: caseId, templateId: templateId);

  ServerFailure<ServerError> serverFailure(int statusCode, {String? code}) =>
      ServerFailure<ServerError>(
        statusCode: statusCode,
        model: ServerError(message: 'failure', code: code),
      );

  test('ready — ссылка на файл', () async {
    whenRender().thenAnswer(
      (_) async => DocumentResponse(
        templateId: templateId,
        status: DocumentStatusDto.ready,
        missingFields: const [],
        file: FileLinkDto(
          url: 'https://files.test/a.docx',
          expiresAt: expiresAt,
          fileName: 'Жалоба.docx',
        ),
      ),
    );

    expect(
      await render(),
      RenderedDocumentReady(
        FileLink(
          url: 'https://files.test/a.docx',
          expiresAt: expiresAt,
          fileName: 'Жалоба.docx',
        ),
      ),
    );
  });

  test('missing_fields — пути недостающих полей', () async {
    whenRender().thenAnswer(
      (_) async => const DocumentResponse(
        templateId: templateId,
        status: DocumentStatusDto.missingFields,
        missingFields: ['claimant.passport', 'claimant.snils'],
      ),
    );

    expect(
      await render(),
      const RenderedDocumentMissingFields([
        'claimant.passport',
        'claimant.snils',
      ]),
    );
  });

  test('ready без ссылки и незнакомый статус — MapFailure', () async {
    whenRender().thenAnswer(
      (_) async => const DocumentResponse(
        templateId: templateId,
        status: DocumentStatusDto.ready,
        missingFields: [],
      ),
    );
    await expectLater(render(), throwsA(isA<MapFailure>()));

    whenRender().thenAnswer(
      (_) async => const DocumentResponse(
        templateId: templateId,
        status: DocumentStatusDto.unknown,
        missingFields: [],
      ),
    );
    await expectLater(render(), throwsA(isA<MapFailure>()));
  });

  test('409 template_unavailable — TemplateUnavailableFailure', () async {
    whenRender().thenThrow(serverFailure(409, code: 'template_unavailable'));

    await expectLater(render(), throwsA(isA<TemplateUnavailableFailure>()));
  });

  test('404 template_not_found — TemplateNotFoundFailure', () async {
    whenRender().thenThrow(serverFailure(404, code: 'template_not_found'));

    await expectLater(render(), throwsA(isA<TemplateNotFoundFailure>()));
  });

  test('404 case_not_found и без кода — CaseNotFoundFailure', () async {
    whenRender().thenThrow(serverFailure(404, code: 'case_not_found'));
    await expectLater(render(), throwsA(isA<CaseNotFoundFailure>()));

    whenRender().thenThrow(serverFailure(404));
    await expectLater(render(), throwsA(isA<CaseNotFoundFailure>()));
  });

  test('500 и 409 с другим кодом — пробрасываются как есть', () async {
    final server = serverFailure(500, code: 'internal');
    whenRender().thenThrow(server);
    await expectLater(render(), throwsA(server));

    final conflict = serverFailure(409, code: 'other');
    whenRender().thenThrow(conflict);
    await expectLater(render(), throwsA(conflict));
  });

  test('нет сети — NoConnectionFailure как есть', () async {
    whenRender().thenThrow(const NoConnectionFailure());

    await expectLater(render(), throwsA(isA<NoConnectionFailure>()));
  });

  group('download', () {
    final file = FileLink(
      url: 'https://files.test/a.docx?sig=1',
      expiresAt: expiresAt,
      fileName: 'Жалоба.docx',
    );

    test('байты по ссылке', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      when(() => downloader.download(file.url)).thenAnswer((_) async => bytes);

      expect(await repository.download(file), bytes);
    });

    test('ошибка сети пробрасывается как есть', () async {
      when(
        () => downloader.download(file.url),
      ).thenAnswer((_) async => throw const NoConnectionFailure());

      await expectLater(
        repository.download(file),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });
}
