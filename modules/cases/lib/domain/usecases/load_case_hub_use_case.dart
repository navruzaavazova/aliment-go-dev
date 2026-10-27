import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_hub_builder.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/failures/case_hub_offline_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';

/// S3: дело, план и черновик анкеты — параллельно, затем каталог по
/// документам плана и прошлым подачам (D68).
///
/// - `404 plan_not_found` — плана нет: S3 черновика или `stop`.
///   `404 case_not_found` — `CaseNotFoundFailure`, повторять нечего.
/// - Что уже пришло, запоминается: «Повторить» добирает недостающее, как
///   на S8. [forget] — перечитать всё (возврат с S8, S5, анкеты).
/// - Дело с ПДн — только в памяти. Без сети — [CaseHubOfflineFailure]
///   со сводкой из кэша списка для шапки (Д-104).
class LoadCaseHubUseCase extends UseCase<CaseHubData, String> {
  LoadCaseHubUseCase({
    required this._caseRepository,
    required this._planRepository,
    required this._catalogRepository,
    required this._draftService,
    required this._resolver,
    required this._clock,
  });

  final CaseRepository _caseRepository;
  final PlanRepository _planRepository;
  final CatalogRepository _catalogRepository;
  final LocalIntakeDraftService _draftService;
  final DeadlineResolver _resolver;
  final AppClock _clock;

  Case? _case;
  Plan? _plan;
  bool _isPlanLoaded = false;

  void forget() {
    _case = null;
    _plan = null;
    _isPlanLoaded = false;
  }

  @override
  Future<CaseHubData> makeRequest(String params) async {
    final draft = _draftService.status();
    try {
      await Future.wait<void>([
        if (_case == null) _loadCase(params),
        if (!_isPlanLoaded) _loadPlan(params),
      ]);
    } on NoConnectionFailure {
      throw CaseHubOfflineFailure(
        cached: await _caseRepository.cachedSummary(params),
      );
    }

    final caseEntity = _case;
    if (caseEntity == null) throw StateError('Дело загружено, но его нет');

    final plan = _plan;
    final catalog = await _catalogRepository.get(
      ensureIds: {
        if (plan != null)
          for (final document in plan.documents) document.templateId,
        for (final submission in caseEntity.facts.submissions)
          submission.templateId,
      },
    );

    return CaseHubBuilder.build(
      caseEntity: caseEntity,
      plan: plan,
      catalog: catalog,
      draft: await draft,
      resolver: _resolver,
      today: _clock.today(),
    );
  }

  Future<void> _loadCase(String caseId) async {
    _case = await _caseRepository.getCase(caseId: caseId);
  }

  Future<void> _loadPlan(String caseId) async {
    try {
      _plan = await _planRepository.getPlan(caseId: caseId);
    } on PlanNotFoundFailure {
      _plan = null;
    }
    _isPlanLoaded = true;
  }
}
