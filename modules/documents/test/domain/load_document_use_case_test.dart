import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/domain/entities/document_outcome.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/usecases/load_document_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import '../support/document_fixture.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

class _MockCaseRepository extends Mock implements CaseRepository {}

class _MockDocumentRepository extends Mock implements DocumentRepository {}

void main() {
  late _MockCatalogRepository catalogRepository;
  late _MockCaseRepository caseRepository;
  late _MockDocumentRepository documentRepository;
  late LoadDocumentUseCase useCase;

  const target = DocumentFixture.arrestTarget;

  setUp(() {
    catalogRepository = _MockCatalogRepository();
    caseRepository = _MockCaseRepository();
    documentRepository = _MockDocumentRepository();
    useCase = LoadDocumentUseCase(
      catalogRepository: catalogRepository,
      caseRepository: caseRepository,
      documentRepository: documentRepository,
    );
    when(() => catalogRepository.get(ensureIds: {target.templateId}))
        .thenAnswer((_) async => DocumentFixture.catalog());
    when(() => caseRepository.getCase(caseId: target.caseId))
        .thenAnswer((_) async => DocumentFixture.caseEntity());
  });

  When<Future<RenderedDocument>> whenRender() => when(
    () => documentRepository.render(
      caseId: target.caseId,
      templateId: target.templateId,
    ),
  );

  Future<DocumentOutcome> load() async {
    final result = await useCase(target);

    return result.fold(
      onFailure: (failure) => throw failure,
      onSuccess: (outcome) => outcome,
    );
  }

  test('шаблона нет в каталоге — ожидание, рендер не вызывается', () async {
    when(() => catalogRepository.get(ensureIds: {target.templateId}))
        .thenAnswer((_) async => DocumentFixture.catalog(hasTemplate: false));

    expect(await load(), isA<DocumentWaiting>());
    verifyNever(
      () => documentRepository.render(
        caseId: any(named: 'caseId'),
        templateId: any(named: 'templateId'),
      ),
    );
  });

  test('missing_fields — поля и паспорт из каталога и дела', () async {
    whenRender().thenAnswer(
      (_) async => RenderedDocumentMissingFields(DocumentFixture.arrestFields),
    );

    expect(
      await load(),
      const DocumentNeedsFields(
        DocumentPassport(
          title: 'Ходатайство об аресте счетов и имущества',
          purpose: 'Арестовать счета и имущество должника в счёт долга',
          addressee: DocumentAddressee(
            bailiffName: 'Смирнова А. В.',
            ospName: 'Тверской ОСП',
          ),
          howToSubmit: 'Лично под штамп или почтой с описью',
          responseTerm: '16 рабочих дней',
        ),
        fields: DocumentFixture.arrestFields,
        item: DocumentFixture.item,
        caseTitle: DocumentFixture.caseTitle,
      ),
    );
  });

  test(
    'missing_fields — сайт ГУФССП по региону дела; без региона — null',
    () async {
      whenRender().thenAnswer(
        (_) async =>
            RenderedDocumentMissingFields(DocumentFixture.arrestFields),
      );
      when(() => caseRepository.getCase(caseId: target.caseId)).thenAnswer(
        (_) async => DocumentFixture.caseEntity(
          enforcement: const Enforcement(region: '54'),
        ),
      );

      final withRegion = await load() as DocumentNeedsFields;
      expect(withRegion.regionSite, DocumentFixture.regionSite);

      when(() => caseRepository.getCase(caseId: target.caseId)).thenAnswer(
        (_) async =>
            DocumentFixture.caseEntity(enforcement: const Enforcement()),
      );

      final noRegion = await load() as DocumentNeedsFields;
      expect(noRegion.regionSite, isNull);
    },
  );

  test('ready — собранный файл', () async {
    whenRender().thenAnswer(
      (_) async => RenderedDocumentReady(
        documentId: DocumentFixture.documentId,
        file: DocumentFixture.link,
      ),
    );

    final outcome = await load();

    expect(outcome, isA<DocumentRendered>());
    expect((outcome as DocumentRendered).file, DocumentFixture.file);
  });

  group('завершённое дело — только чтение (AG-0031)', () {
    void whenStatus(CaseStatus status) => when(
      () => caseRepository.getCase(caseId: target.caseId),
    ).thenAnswer((_) async => DocumentFixture.caseEntity(status: status));

    test('missing_fields и ready — isArchived', () async {
      whenStatus(CaseStatus.archived);
      whenRender().thenAnswer(
        (_) async =>
            RenderedDocumentMissingFields(DocumentFixture.arrestFields),
      );
      expect((await load() as DocumentNeedsFields).isArchived, isTrue);

      whenRender().thenAnswer(
        (_) async => RenderedDocumentReady(
          documentId: DocumentFixture.documentId,
          file: DocumentFixture.link,
        ),
      );
      expect((await load() as DocumentRendered).isArchived, isTrue);
    });

    test('шаблон готовится — isArchived', () async {
      whenStatus(CaseStatus.archived);
      when(() => catalogRepository.get(ensureIds: {target.templateId}))
          .thenAnswer((_) async => DocumentFixture.catalog(hasTemplate: false));

      expect((await load() as DocumentWaiting).isArchived, isTrue);
    });

    test('незнакомый статус — в работе', () async {
      whenStatus(CaseStatus.unknown);
      whenRender().thenAnswer(
        (_) async =>
            RenderedDocumentMissingFields(DocumentFixture.arrestFields),
      );

      expect((await load() as DocumentNeedsFields).isArchived, isFalse);
    });
  });

  test('409 template_unavailable — ожидание: каталог устарел', () async {
    whenRender().thenThrow(const TemplateUnavailableFailure());

    expect(await load(), isA<DocumentWaiting>());
  });

  test('документа нет в каталоге — TemplateNotFoundFailure', () async {
    when(() => catalogRepository.get(ensureIds: {target.templateId}))
        .thenAnswer((_) async => Catalog(version: 'v4', items: const []));

    await expectLater(load(), throwsA(isA<TemplateNotFoundFailure>()));
  });

  test('упали дело и рендер — наверх ошибка дела', () async {
    when(() => caseRepository.getCase(caseId: target.caseId))
        .thenThrow(const CaseNotFoundFailure());
    whenRender().thenThrow(const NoConnectionFailure());

    await expectLater(load(), throwsA(isA<CaseNotFoundFailure>()));
  });

  test('рендер без сети — ошибка рендера', () async {
    whenRender().thenThrow(const NoConnectionFailure());

    await expectLater(load(), throwsA(isA<NoConnectionFailure>()));
  });

  group('адресат', () {
    Future<DocumentAddressee?> addresseeOf(Enforcement enforcement) async {
      when(() => caseRepository.getCase(caseId: target.caseId)).thenAnswer(
        (_) async => DocumentFixture.caseEntity(enforcement: enforcement),
      );
      whenRender().thenAnswer(
        (_) async => RenderedDocumentMissingFields(const []),
      );

      return (await load()).passport.addressee;
    }

    test('без пристава — только ОСП', () async {
      expect(
        await addresseeOf(const Enforcement(osp: Osp(name: 'Тверской ОСП'))),
        const DocumentAddressee(ospName: 'Тверской ОСП'),
      );
    });

    test('ни пристава, ни ОСП — строки нет; пустая строка — как нет', () async {
      expect(
        await addresseeOf(
          const Enforcement(
            bailiffName: ' ',
            osp: Osp(name: ''),
          ),
        ),
        isNull,
      );
    });
  });

  test('пробельный текст каталога — строки паспорта нет', () async {
    whenRender().thenAnswer(
      (_) async => RenderedDocumentMissingFields(const []),
    );

    expect((await load()).passport.whenToSubmit, isNull);
  });
  group('подача по плану (AG-0022)', () {
    final markTarget = DocumentFixture.markTarget;
    final earlier = Submission(
      templateId: markTarget.templateId,
      submittedAt: DateTime(2026, 9, 20),
      deliveredAt: DateTime(2026, 9, 20),
      channel: SubmissionChannel.post,
    );

    Future<DocumentOutcome> loadMark(
      List<Submission> submissions, {
      DocumentTarget? target,
    }) async {
      final opened = target ?? markTarget;
      when(() => catalogRepository.get(ensureIds: {opened.templateId}))
          .thenAnswer((_) async => DocumentFixture.catalog());
      when(() => caseRepository.getCase(caseId: opened.caseId)).thenAnswer(
        (_) async => DocumentFixture.caseEntity(submissions: submissions),
      );
      when(
        () => documentRepository.render(
          caseId: opened.caseId,
          templateId: opened.templateId,
        ),
      ).thenAnswer(
        (_) async => RenderedDocumentReady(
          documentId: DocumentFixture.documentId,
          file: DocumentFixture.link,
        ),
      );

      final result = await useCase(opened);

      return result.fold(
        onFailure: (failure) => throw failure,
        onSuccess: (outcome) => outcome,
      );
    }

    test('подача после плана — в собранном документе', () async {
      final outcome = await loadMark([earlier, DocumentFixture.submission]);

      expect(
        (outcome as DocumentRendered).submission,
        DocumentFixture.submission,
      );
      expect(outcome.item, DocumentFixture.catalogItem());
    });

    test('подача до плана (из анкеты) — не подан', () async {
      final outcome = await loadMark([earlier]);

      expect((outcome as DocumentRendered).submission, isNull);
    });

    test('без дня плана — не подан', () async {
      final submissions = [DocumentFixture.submission];
      final outcome = await loadMark(
        submissions,
        target: DocumentFixture.arrestTarget,
      );

      expect((outcome as DocumentRendered).submission, isNull);
    });
  });
}
