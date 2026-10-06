import 'package:reference/domain/entities/catalog.dart';

/// Каталог документов: `GET /api/v1/catalog` с кэшем на устройстве.
///
/// Ошибки — `AppFailure` как пришли из сети (D42).
abstract interface class CatalogRepository {
  /// Каталог из кэша; кэша нет или в нём нет какого-то из [ensureIds] —
  /// с сервера, с перезаписью кэша: каталог на сервере обновился.
  ///
  /// Id, которого нет и в свежем каталоге, — не ошибка: строку документа
  /// решает скрыть экран.
  ///
  /// [requireGroups] — нужны группы каталога (S4.5a, D60): кэш без них
  /// (до AG-0020) неполный, как без нужного id. Сервер без групп — не
  /// ошибка репозитория: `groups == null` разбирает вызывающий.
  Future<Catalog> get({
    Set<String> ensureIds = const {},
    bool requireGroups = false,
  });
}
