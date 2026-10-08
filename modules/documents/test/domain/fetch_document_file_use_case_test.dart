import 'dart:typed_data';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/usecases/fetch_document_file_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/document_fixture.dart';

class _MockDocumentRepository extends Mock implements DocumentRepository {}

class _FixedClock implements AppClock {
  _FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime now() => _now;
}

void main() {
  late _MockDocumentRepository repository;

  final link = DocumentFixture.link;
  final fresh = FileLink(
    url: 'https://files.test/a.docx?sig=2',
    expiresAt: DateTime.utc(2026, 10, 7, 13),
    fileName: link.fileName,
  );
  final bytes = DocumentFixture.bytes;

  setUp(() {
    repository = _MockDocumentRepository();
    when(() => repository.fileLink(DocumentFixture.documentId))
        .thenAnswer((_) async => fresh);
    when(() => repository.download(fresh)).thenAnswer((_) async => bytes);
  });

  Future<Result<AppFailure, Uint8List>> fetch(DateTime now) async =>
      FetchDocumentFileUseCase(
        documentRepository: repository,
        clock: _FixedClock(now),
      )(DocumentFixture.file);

  final beforeExpiry = DateTime.utc(2026, 10, 7, 11);
  final afterExpiry = DateTime.utc(2026, 10, 7, 12, 1);

  test('ссылка живая — качаем по ней, новую не просим', () async {
    when(() => repository.download(link)).thenAnswer((_) async => bytes);

    expect(
      await fetch(beforeExpiry),
      Result<AppFailure, Uint8List>.success(bytes),
    );
    verifyNever(() => repository.fileLink(any()));
  });

  test('ссылка протухла по сроку — сразу новая, без пересборки', () async {
    expect(
      await fetch(afterExpiry),
      Result<AppFailure, Uint8List>.success(bytes),
    );
    verifyNever(() => repository.download(link));
    verifyNever(
      () => repository.render(
        caseId: any(named: 'caseId'),
        templateId: any(named: 'templateId'),
      ),
    );
  });

  test('хранилище ответило 403 — новая ссылка и повтор', () async {
    when(() => repository.download(link))
        .thenThrow(const UnauthorizedFailure(statusCode: 403));

    expect(
      await fetch(beforeExpiry),
      Result<AppFailure, Uint8List>.success(bytes),
    );
    verify(() => repository.fileLink(DocumentFixture.documentId)).called(1);
  });

  test('другая ошибка — как есть, новой ссылки нет', () async {
    when(() => repository.download(link))
        .thenThrow(const NoConnectionFailure());

    expect(
      await fetch(beforeExpiry),
      const Result<AppFailure, Uint8List>.failure(NoConnectionFailure()),
    );
    verifyNever(() => repository.fileLink(any()));
  });

  test('409 document_not_ready на новой ссылке — наверх', () async {
    when(() => repository.fileLink(DocumentFixture.documentId))
        .thenThrow(const DocumentNotReadyFailure());

    expect(
      await fetch(afterExpiry),
      const Result<AppFailure, Uint8List>.failure(DocumentNotReadyFailure()),
    );
  });
}
