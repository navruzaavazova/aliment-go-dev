import 'dart:typed_data';

import 'package:case_data/data/data_source/documents_remote_data_source.dart';
import 'package:case_data/data/dto/document_response.dart';
import 'package:case_data/data/repository/document_repository_impl.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/entities/missing_field.dart';
import 'package:case_data/domain/entities/rendered_document.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/document_not_found_failure.dart';
import 'package:case_data/domain/failures/document_not_ready_failure.dart';
import 'package:case_data/domain/failures/field_validation_failure.dart';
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
    () => remote.render(
      caseId: caseId,
      templateId: templateId,
      transientFacts: any(named: 'transientFacts'),
    ),
  );

  Future<RenderedDocument> render() =>
      repository.render(caseId: caseId, templateId: templateId);

  ServerFailure<ServerError> serverFailure(
    int statusCode, {
    String? code,
    Map<String, dynamic> details = const {},
  }) => ServerFailure<ServerError>(
    statusCode: statusCode,
    model: ServerError(message: 'failure', code: code, details: details),
  );

  test('ready — ссылка на файл', () async {
    whenRender().thenAnswer(
      (_) async => DocumentResponse(
        id: 'doc-1',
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
        documentId: 'doc-1',
        file: FileLink(
          url: 'https://files.test/a.docx',
          expiresAt: expiresAt,
          fileName: 'Жалоба.docx',
        ),
      ),
    );
    verify(() => remote.render(caseId: caseId, templateId: templateId))
        .called(1);
  });

  test(
    'missing_fields — поля дозаполнения, незнакомый kind — unknown',
    () async {
      whenRender().thenAnswer(
        (_) async => const DocumentResponse(
          id: 'doc-1',
          templateId: templateId,
          status: DocumentStatusDto.missingFields,
          missingFields: [
            MissingFieldDto(
              field: 'creditor.snils',
              label: 'СНИЛС',
              hint: '123-456-789 01',
              isRequired: true,
              kind: MissingFieldKindDto.text,
              group: 'Паспорт взыскателя',
              isTransient: true,
            ),
            MissingFieldDto(
              field: 'debtor_profile.employer_name',
              label: 'Место работы должника',
              isRequired: false,
              kind: MissingFieldKindDto.unknown,
              affectsParagraph: 'об аресте зарплаты',
              isTransient: false,
            ),
            MissingFieldDto(
              field: 'complaint.new_circumstances',
              label: 'Новые обстоятельства о должнике',
              isRequired: false,
              kind: MissingFieldKindDto.multiline,
              group: 'Если есть что добавить',
              isTransient: true,
              maxLength: 1000,
              notice: MissingFieldNoticeDto.documentOnly,
            ),
            MissingFieldDto(
              field: 'enforcement.ufssp.address',
              label: 'Адрес ГУФССП',
              isRequired: true,
              kind: MissingFieldKindDto.text,
              group: 'ГУФССП вашего региона',
              isTransient: false,
              notice: MissingFieldNoticeDto.unknown,
            ),
          ],
        ),
      );

      expect(
        await render(),
        RenderedDocumentMissingFields(const [
          MissingField(
            field: 'creditor.snils',
            label: 'СНИЛС',
            hint: '123-456-789 01',
            isRequired: true,
            kind: MissingFieldKind.text,
            group: 'Паспорт взыскателя',
            isTransient: true,
          ),
          MissingField(
            field: 'debtor_profile.employer_name',
            label: 'Место работы должника',
            isRequired: false,
            kind: MissingFieldKind.unknown,
            affectsParagraph: 'об аресте зарплаты',
            isTransient: false,
          ),
          MissingField(
            field: 'complaint.new_circumstances',
            label: 'Новые обстоятельства о должнике',
            isRequired: false,
            kind: MissingFieldKind.multiline,
            group: 'Если есть что добавить',
            isTransient: true,
            maxLength: 1000,
            notice: MissingFieldNotice.documentOnly,
          ),
          MissingField(
            field: 'enforcement.ufssp.address',
            label: 'Адрес ГУФССП',
            isRequired: true,
            kind: MissingFieldKind.text,
            group: 'ГУФССП вашего региона',
            isTransient: false,
            notice: MissingFieldNotice.unknown,
          ),
        ]),
      );
    },
  );

  test('transient_facts — патч уходит картой, пустой — без тела', () async {
    whenRender().thenAnswer(
      (_) async => const DocumentResponse(
        id: 'doc-1',
        templateId: templateId,
        status: DocumentStatusDto.missingFields,
        missingFields: [],
      ),
    );

    await repository.render(
      caseId: caseId,
      templateId: templateId,
      transientFacts: FactsPatch.fromPaths(const {'creditor.snils': '1'}),
    );
    await repository.render(
      caseId: caseId,
      templateId: templateId,
      transientFacts: FactsPatch.fromPaths(const {}),
    );

    verify(
      () => remote.render(
        caseId: caseId,
        templateId: templateId,
        transientFacts: const {
          'creditor': {'snils': '1'},
        },
      ),
    ).called(1);
    verify(() => remote.render(caseId: caseId, templateId: templateId))
        .called(1);
  });

  test('422 validation_error — FieldValidationFailure', () async {
    whenRender().thenThrow(
      serverFailure(
        422,
        code: 'validation_error',
        details: const {
          'fields': ['creditor.snils'],
          'field_messages': {'creditor.snils': 'Контрольное число'},
        },
      ),
    );

    await expectLater(
      render(),
      throwsA(
        isA<FieldValidationFailure>().having(
          (f) => f.fieldMessages,
          'fieldMessages',
          {'creditor.snils': 'Контрольное число'},
        ),
      ),
    );
  });

  test('ready без ссылки и незнакомый статус — MapFailure', () async {
    whenRender().thenAnswer(
      (_) async => const DocumentResponse(
        id: 'doc-1',
        templateId: templateId,
        status: DocumentStatusDto.ready,
        missingFields: [],
      ),
    );
    await expectLater(render(), throwsA(isA<MapFailure>()));

    whenRender().thenAnswer(
      (_) async => const DocumentResponse(
        id: 'doc-1',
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

  group('fileLink', () {
    Future<FileLink> fileLink() => repository.fileLink('doc-1');

    test('новая ссылка', () async {
      when(() => remote.fileLink('doc-1')).thenAnswer(
        (_) async => FileLinkDto(
          url: 'https://files.test/b.docx?sig=2',
          expiresAt: expiresAt,
          fileName: 'Жалоба.docx',
        ),
      );

      expect(
        await fileLink(),
        FileLink(
          url: 'https://files.test/b.docx?sig=2',
          expiresAt: expiresAt,
          fileName: 'Жалоба.docx',
        ),
      );
    });

    test('409 document_not_ready — DocumentNotReadyFailure', () async {
      when(() => remote.fileLink('doc-1'))
          .thenThrow(serverFailure(409, code: 'document_not_ready'));

      await expectLater(fileLink(), throwsA(isA<DocumentNotReadyFailure>()));
    });

    test('404 — DocumentNotFoundFailure', () async {
      when(() => remote.fileLink('doc-1'))
          .thenThrow(serverFailure(404, code: 'document_not_found'));

      await expectLater(fileLink(), throwsA(isA<DocumentNotFoundFailure>()));
    });

    test('прочее — как пришло', () async {
      final server = serverFailure(500);
      when(() => remote.fileLink('doc-1')).thenThrow(server);

      await expectLater(fileLink(), throwsA(server));
    });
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
      when(() => downloader.download(file.url))
          .thenAnswer((_) async => throw const NoConnectionFailure());

      await expectLater(
        repository.download(file),
        throwsA(isA<NoConnectionFailure>()),
      );
    });
  });
}
