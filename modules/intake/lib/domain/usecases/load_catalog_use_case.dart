import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';

/// Каталог документов для подач S4.5: выбор документа и названия в списке.
///
/// [Set] — `template_id`, которые обязательно должны быть в каталоге:
/// подачи из черновика. Нет в кэше — каталог перечитывается с сервера.
/// Ошибки — `AppFailure` из сети как есть (D42); офлайн с кэшем каталог
/// отдаётся из кэша.
class LoadCatalogUseCase extends UseCase<Catalog, Set<String>> {
  const LoadCatalogUseCase({required this._catalogRepository});

  final CatalogRepository _catalogRepository;

  @override
  Future<Catalog> makeRequest(Set<String> params) =>
      _catalogRepository.get(ensureIds: params);
}
