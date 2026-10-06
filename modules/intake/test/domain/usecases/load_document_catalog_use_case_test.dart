import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/usecases/load_document_catalog_use_case.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

AppFailure? failureOf<V>(Result<AppFailure, V> result) =>
    result.fold(onFailure: (failure) => failure, onSuccess: (_) => null);

void main() {
  late _MockCatalogRepository repository;
  late LoadDocumentCatalogUseCase useCase;

  const item = CatalogItem(id: 'a', title: 'Документ', hasTemplate: true);

  setUp(() {
    repository = _MockCatalogRepository();
    useCase = LoadDocumentCatalogUseCase(catalogRepository: repository);
  });

  void stubCatalog(Catalog catalog) =>
      when(() => repository.get(requireGroups: true))
          .thenAnswer((_) async => catalog);

  test('каталог с группами — секции, запрошен с requireGroups', () async {
    stubCatalog(
      Catalog(
        version: 'v3',
        items: const [item],
        groups: [
          CatalogGroup(code: 'g', title: 'Группа', templateIds: const ['a']),
        ],
      ),
    );

    final result = await useCase(const EmptyUseCaseParams());

    expect(result.fold(onFailure: (_) => null, onSuccess: (s) => s.count), 1);
    verify(() => repository.get(requireGroups: true)).called(1);
  });

  test('сервер без groups — ParseFailure, а не пустой каталог', () async {
    stubCatalog(Catalog(version: 'v3', items: const [item]));

    final result = await useCase(const EmptyUseCaseParams());

    expect(failureOf(result), isA<ParseFailure>());
  });

  test('ошибка сети — как есть', () async {
    when(() => repository.get(requireGroups: true))
        .thenThrow(const NoConnectionFailure());

    final result = await useCase(const EmptyUseCaseParams());

    expect(failureOf(result), isA<NoConnectionFailure>());
  });
}
