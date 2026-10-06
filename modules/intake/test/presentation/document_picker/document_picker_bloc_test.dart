import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/presentation/document_picker/bloc/document_picker_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_mocks.dart';

void main() {
  late MockLoadCatalogUseCase loadCatalog;

  setUpAll(() => registerFallbackValue(<String>{}));

  setUp(() => loadCatalog = MockLoadCatalogUseCase());

  DocumentPickerBloc build() => DocumentPickerBloc(loadCatalog: loadCatalog);

  void answer(Result<AppFailure, Catalog> result) =>
      when(() => loadCatalog(any())).thenAnswer((_) async => result);

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'каталог — списком в его порядке',
    setUp: () =>
        answer(Result<AppFailure, Catalog>.success(CatalogFixture.catalog)),
    build: build,
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => <DocumentPickerState>[
      const DocumentPickerState(),
      DocumentPickerState(
        status: DocumentPickerStatus.loaded,
        items: CatalogFixture.catalog.items,
      ),
    ],
    verify: (_) => verify(() => loadCatalog(const <String>{})).called(1),
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'нет сети и кэша — «нет сети»',
    setUp: () => answer(
      const Result<AppFailure, Catalog>.failure(NoConnectionFailure()),
    ),
    build: build,
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => const <DocumentPickerState>[
      DocumentPickerState(),
      DocumentPickerState(status: DocumentPickerStatus.offline),
    ],
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'сервер ответил ошибкой — «что-то пошло не так»',
    setUp: () => answer(
      const Result<AppFailure, Catalog>.failure(
        CustomFailure(message: 'server error'),
      ),
    ),
    build: build,
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => const <DocumentPickerState>[
      DocumentPickerState(),
      DocumentPickerState(status: DocumentPickerStatus.failed),
    ],
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    '«Повторить» — снова загрузка, затем список',
    setUp: () =>
        answer(Result<AppFailure, Catalog>.success(CatalogFixture.catalog)),
    build: build,
    seed: () => const DocumentPickerState(status: DocumentPickerStatus.offline),
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => <DocumentPickerState>[
      const DocumentPickerState(),
      DocumentPickerState(
        status: DocumentPickerStatus.loaded,
        items: CatalogFixture.catalog.items,
      ),
    ],
  );
}
