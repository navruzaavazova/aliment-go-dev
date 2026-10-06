import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:intake/presentation/document_picker/bloc/document_picker_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_mocks.dart';

void main() {
  late MockLoadDocumentCatalogUseCase loadCatalog;

  final sections = CatalogFixture.sections;

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() => loadCatalog = MockLoadDocumentCatalogUseCase());

  DocumentPickerBloc build() => DocumentPickerBloc(loadCatalog: loadCatalog);

  void answer(Result<AppFailure, CatalogSections> result) =>
      when(() => loadCatalog(any())).thenAnswer((_) async => result);

  final loaded = DocumentPickerState(
    status: DocumentPickerStatus.loaded,
    catalog: sections,
    visible: sections.sections,
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'каталог — все группы, дубли во всех',
    setUp: () => answer(Result<AppFailure, CatalogSections>.success(sections)),
    build: build,
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => <DocumentPickerState>[const DocumentPickerState(), loaded],
    verify: (bloc) {
      verify(() => loadCatalog(any())).called(1);
      expect(bloc.state.count, 4);
    },
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'нет сети, кэша с группами нет — «нет сети»',
    setUp: () => answer(
      const Result<AppFailure, CatalogSections>.failure(NoConnectionFailure()),
    ),
    build: build,
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => const <DocumentPickerState>[
      DocumentPickerState(),
      DocumentPickerState(status: DocumentPickerStatus.offline),
    ],
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'сервер ответил ошибкой или без групп — «что-то пошло не так»',
    setUp: () => answer(
      const Result<AppFailure, CatalogSections>.failure(ParseFailure()),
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
    setUp: () => answer(Result<AppFailure, CatalogSections>.success(sections)),
    build: build,
    seed: () => const DocumentPickerState(status: DocumentPickerStatus.offline),
    act: (bloc) => bloc.add(const DocumentPickerRequestedEvent()),
    expect: () => <DocumentPickerState>[const DocumentPickerState(), loaded],
  );

  blocTest<DocumentPickerBloc, DocumentPickerState>(
    'поиск — только совпадения, очистка — снова все группы',
    build: build,
    seed: () => loaded,
    act: (bloc) => bloc
      ..add(const DocumentPickerQueryChangedEvent('жалоба'))
      ..add(const DocumentPickerQueryChangedEvent('')),
    expect: () => <DocumentPickerState>[
      DocumentPickerState(
        status: DocumentPickerStatus.loaded,
        catalog: sections,
        query: 'жалоба',
        visible: sections.filter('жалоба'),
      ),
      loaded,
    ],
    verify: (bloc) => expect(sections.filter('жалоба'), hasLength(1)),
  );
}
