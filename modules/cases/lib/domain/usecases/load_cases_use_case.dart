import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/tokens.dart';

/// S2: список дел, черновик анкеты и гостевые пометки — параллельно (D68,
/// D69). «Сегодня» — для истёкшего срока жалобы.
///
/// Гость — без запроса: дел на сервере у него нет, а `401` увёл бы
/// в обработчик сессии (D51). Черновик и пометки исключений не бросают.
///
/// Нет сети или `5xx` — список из кэша последнего удачного ответа
/// с причиной (Д-104, D70); кэша нет — ошибка наверх, экран различает её
/// сам. Прочие ошибки кэш не подменяет: `4xx` — не «сервер лёг».
class LoadCasesUseCase extends UseCase<CasesOverview, EmptyUseCaseParams> {
  const LoadCasesUseCase({
    required this._caseRepository,
    required this._draftService,
    required this._visitService,
    required this._tokensService,
    required this._clock,
  });

  final CaseRepository _caseRepository;
  final LocalIntakeDraftService _draftService;
  final CaseVisitService _visitService;
  final TokensService _tokensService;
  final AppClock _clock;

  @override
  Future<CasesOverview> makeRequest(EmptyUseCaseParams params) async {
    final isGuest = !await _tokensService.hasLiveSession();

    if (isGuest) {
      return CasesBuilder.build(
        cases: const [],
        draft: await _draftService.status(),
        transferred: const {},
        today: _clock.today(),
        isGuest: true,
      );
    }

    // Все три уходят сразу; черновик и пометки не бросают — ждать их
    // по очереди безопасно, ошибка списка не потеряется.
    final draft = _draftService.status();
    final transferred = _visitService.transferred();
    final (list, staleReason) = await _listOrCache();

    // Список с сервера — полный: отметки удалённых дел больше не нужны.
    // Из кэша — нет: он мог устареть.
    if (staleReason == null) {
      await _visitService.retainOnly({for (final summary in list) summary.id});
    }

    return CasesBuilder.build(
      cases: list,
      draft: await draft,
      transferred: await transferred,
      today: _clock.today(),
      isGuest: false,
      staleReason: staleReason,
    );
  }

  /// Список с сервера; нет сети или `5xx` — из кэша с причиной.
  Future<(List<CaseSummary>, CasesStaleReason?)> _listOrCache() async {
    try {
      return (await _caseRepository.listCases(), null);
    } on AppFailure catch (failure) {
      final reason = staleReasonOf(failure);
      final cached = reason == null
          ? null
          : await _caseRepository.cachedCases();
      if (cached == null) rethrow;

      return (cached, reason);
    }
  }

  /// Нет сети или сервер лёг — то, что кэш прикрывает (SPEC AG-0031 §5).
  static CasesStaleReason? staleReasonOf(AppFailure failure) =>
      switch (failure) {
        NoConnectionFailure() => CasesStaleReason.offline,
        NetworkFailure(:final statusCode) when statusCode >= 500 =>
          CasesStaleReason.serverError,
        // Тело `5xx` не разобралось или не пришло — тоже «сервер».
        NetworkInfraFailure() || ParseFailure() => CasesStaleReason.serverError,
        _ => null,
      };
}
