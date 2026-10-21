import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/tokens.dart';

/// S2: список дел, черновик анкеты и отметки «открыто» — параллельно (D68).
///
/// Гость — без запроса: дел на сервере у него нет, а `401` увёл бы
/// в обработчик сессии, который стирает черновики (D51). Черновик
/// и отметки исключений не бросают; ошибка списка — наверх, экран
/// показывает «Нет связи». Кэша нет (followups §18).
class LoadCasesUseCase extends UseCase<CasesOverview, EmptyUseCaseParams> {
  const LoadCasesUseCase({
    required this._caseRepository,
    required this._draftService,
    required this._visitService,
    required this._tokensService,
  });

  final CaseRepository _caseRepository;
  final LocalIntakeDraftService _draftService;
  final CaseVisitService _visitService;
  final TokensService _tokensService;

  @override
  Future<CasesOverview> makeRequest(EmptyUseCaseParams params) async {
    final isGuest = !await _tokensService.hasLiveSession();

    if (isGuest) {
      return CasesBuilder.build(
        cases: const [],
        draft: await _draftService.status(),
        lastOpened: const {},
        isGuest: true,
      );
    }

    // Все три уходят сразу; черновик и отметки не бросают — ждать их
    // по очереди безопасно, ошибка списка не потеряется.
    final cases = _caseRepository.listCases();
    final draft = _draftService.status();
    final lastOpened = _visitService.lastOpened();
    final list = await cases;

    // Список с сервера — полный: отметки удалённых дел больше не нужны.
    await _visitService.retainOnly({for (final summary in list) summary.id});

    return CasesBuilder.build(
      cases: list,
      draft: await draft,
      lastOpened: await lastOpened,
      isGuest: false,
    );
  }
}
