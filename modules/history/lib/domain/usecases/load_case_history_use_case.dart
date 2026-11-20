import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Страница журнала дела S10 с каталогом для неё (D72, D79): каталог —
/// названия документов в ответах пристава и в «Подготовлен документ «…»»
/// (D80). Банк вопросов S10 больше
/// не нужен: ходов с уточнениями в ленте нет (D79).
///
/// Каталог — с id ответов страницы (его кэш на устройстве). Ошибка любого
/// из двух — ошибка страницы: без каталога — ответ пристава без документа.
class LoadCaseHistoryUseCase
    extends UseCase<CaseHistoryChunk, LoadCaseHistoryParams> {
  LoadCaseHistoryUseCase({
    required this._historyRepository,
    required this._catalogRepository,
  });

  final CaseHistoryRepository _historyRepository;
  final CatalogRepository _catalogRepository;

  @override
  Future<CaseHistoryChunk> makeRequest(LoadCaseHistoryParams params) async {
    final page = await _historyRepository.getHistory(
      caseId: params.caseId,
      cursor: params.cursor,
    );
    final ids = {
      for (final item in page.items)
        ?switch (item) {
          HistoryResponse(:final templateId) => templateId,
          // Название — только у одного документа; у набора — число.
          HistoryDocumentsPrepared(templateIds: [final templateId]) =>
            templateId,
          _ => null,
        },
    };
    final catalog = await _catalogRepository.get(ensureIds: ids);

    return CaseHistoryChunk(page: page, catalog: catalog);
  }
}

class LoadCaseHistoryParams extends Equatable {
  const LoadCaseHistoryParams({required this.caseId, this.cursor});

  final String caseId;

  /// `null` — первая страница.
  final String? cursor;

  @override
  List<Object?> get props => [caseId, cursor];
}

/// Страница и каталог к ней.
class CaseHistoryChunk extends Equatable {
  const CaseHistoryChunk({required this.page, required this.catalog});

  final CaseHistoryPage page;
  final Catalog catalog;

  @override
  List<Object?> get props => [page, catalog];
}
