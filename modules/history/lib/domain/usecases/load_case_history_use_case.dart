import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Страница журнала дела S10 со справочниками для неё (D72): банк вопросов —
/// тексты уточнений, каталог — названия документов в ответах пристава.
///
/// Банк грузится один раз на экран, каталог — с id ответов страницы (его
/// кэш на устройстве). Ошибка любого из трёх — ошибка страницы: без банка
/// уточнения не показать, без каталога — ответ пристава без документа.
class LoadCaseHistoryUseCase
    extends UseCase<CaseHistoryChunk, LoadCaseHistoryParams> {
  LoadCaseHistoryUseCase({
    required this._historyRepository,
    required this._questionBankRepository,
    required this._catalogRepository,
  });

  final CaseHistoryRepository _historyRepository;
  final QuestionBankRepository _questionBankRepository;
  final CatalogRepository _catalogRepository;

  QuestionBank? _bank;

  @override
  Future<CaseHistoryChunk> makeRequest(LoadCaseHistoryParams params) async {
    // `Future.wait`, а не `.wait` у record: тот бросает `ParallelWaitError`,
    // а экрану нужна сама `AppFailure`.
    CaseHistoryPage? page;
    await Future.wait<void>([
      _historyRepository
          .getHistory(caseId: params.caseId, cursor: params.cursor)
          .then((value) => page = value),
      _loadBank(),
    ]);
    final bank = _bank;
    final loaded = page;
    if (loaded == null || bank == null) {
      throw StateError('Страница и банк загружены, но их нет');
    }
    final ids = {
      for (final item in loaded.items)
        if (item is HistoryResponse) item.templateId,
    };
    final catalog = await _catalogRepository.get(ensureIds: ids);

    return CaseHistoryChunk(page: loaded, bank: bank, catalog: catalog);
  }

  Future<void> _loadBank() async {
    _bank ??= await _questionBankRepository.get();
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

/// Страница и справочники к ней.
class CaseHistoryChunk extends Equatable {
  const CaseHistoryChunk({
    required this.page,
    required this.bank,
    required this.catalog,
  });

  final CaseHistoryPage page;
  final QuestionBank bank;
  final Catalog catalog;

  @override
  List<Object?> get props => [page, bank, catalog];
}
