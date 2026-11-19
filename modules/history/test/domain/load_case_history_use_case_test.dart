import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import '../support/history_fixture.dart';

class _MockHistory extends Mock implements CaseHistoryRepository {}

class _MockCatalog extends Mock implements CatalogRepository {}

void main() {
  late _MockHistory history;
  late _MockCatalog catalog;
  late LoadCaseHistoryUseCase useCase;

  setUp(() {
    history = _MockHistory();
    catalog = _MockCatalog();
    useCase = LoadCaseHistoryUseCase(
      historyRepository: history,
      catalogRepository: catalog,
    );
    when(
      () => history.getHistory(
        caseId: any(named: 'caseId'),
        cursor: any(named: 'cursor'),
      ),
    ).thenAnswer(
      (_) async =>
          CaseHistoryPage(items: HistoryFixture.firstPage, nextCursor: 'page2'),
    );
    when(() => catalog.get(ensureIds: any(named: 'ensureIds')))
        .thenAnswer((_) async => HistoryFixture.catalog);
  });

  test('каталог — документы ответов и одиночных подготовленных', () async {
    final result = await useCase(
      const LoadCaseHistoryParams(caseId: HistoryFixture.caseId),
    );

    final chunk = result.fold(
      onSuccess: (chunk) => chunk,
      onFailure: (failure) => fail('$failure'),
    );
    expect(chunk.page.nextCursor, 'page2');
    expect(chunk.catalog, HistoryFixture.catalog);
    verify(
      () => catalog.get(
        ensureIds: {'pet_admin_liability', 'pet_arrest_accounts_property'},
      ),
    ).called(1);
  });

  test('курсор — в запрос', () async {
    await useCase(
      const LoadCaseHistoryParams(
        caseId: HistoryFixture.caseId,
        cursor: 'page2',
      ),
    );

    verify(
      () => history.getHistory(caseId: HistoryFixture.caseId, cursor: 'page2'),
    ).called(1);
  });

  test('ошибка журнала — сама AppFailure, а не обёртка', () async {
    when(
      () => history.getHistory(
        caseId: any(named: 'caseId'),
        cursor: any(named: 'cursor'),
      ),
    ).thenThrow(const CaseNotFoundFailure());

    final result = await useCase(
      const LoadCaseHistoryParams(caseId: HistoryFixture.caseId),
    );

    expect(
      result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
      isA<CaseNotFoundFailure>(),
    );
  });

  test('каталог не загрузился — ошибка страницы', () async {
    when(() => catalog.get(ensureIds: any(named: 'ensureIds')))
        .thenThrow(const NoConnectionFailure());

    final result = await useCase(
      const LoadCaseHistoryParams(caseId: HistoryFixture.caseId),
    );

    expect(
      result.fold(onSuccess: (_) => null, onFailure: (failure) => failure),
      isA<NoConnectionFailure>(),
    );
  });
}
