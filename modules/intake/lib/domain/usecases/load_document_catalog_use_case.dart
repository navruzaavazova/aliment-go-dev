import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:reference/reference.dart';

/// Каталог S4.5a по группам (D60). Кэш без групп (до AG-0020) для него
/// неполный — репозиторий идёт в сеть; офлайн с таким кэшем — ошибка сети.
///
/// Сервер ответил без `groups` — нарушение схемы `Catalog`, [ParseFailure]:
/// пустой каталог показывать нельзя.
class LoadDocumentCatalogUseCase
    extends UseCase<CatalogSections, EmptyUseCaseParams> {
  const LoadDocumentCatalogUseCase({required this._catalogRepository});

  final CatalogRepository _catalogRepository;

  @override
  Future<CatalogSections> makeRequest(EmptyUseCaseParams params) async {
    final catalog = await _catalogRepository.get(requireGroups: true);
    if (catalog.groups == null) {
      throw const ParseFailure(message: 'Catalog without groups');
    }

    return CatalogSections.from(catalog);
  }
}
