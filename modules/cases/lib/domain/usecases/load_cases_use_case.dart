import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/tokens.dart';

/// S2: список дел, черновик анкеты и гостевые пометки — параллельно (D68,
/// D69). «Сегодня» — для истёкшего срока жалобы.
///
/// Гость — без запроса: дел на сервере у него нет, а `401` увёл бы
/// в обработчик сессии, который стирает черновики (D51). Черновик
/// и пометки исключений не бросают; ошибка списка — наверх, экран
/// показывает «Нет связи». Кэша нет (followups §18).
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
    final cases = _caseRepository.listCases();
    final draft = _draftService.status();
    final transferred = _visitService.transferred();
    final list = await cases;

    // Список с сервера — полный: отметки удалённых дел больше не нужны.
    await _visitService.retainOnly({for (final summary in list) summary.id});

    return CasesBuilder.build(
      cases: list,
      draft: await draft,
      transferred: await transferred,
      today: _clock.today(),
      isGuest: false,
    );
  }
}
