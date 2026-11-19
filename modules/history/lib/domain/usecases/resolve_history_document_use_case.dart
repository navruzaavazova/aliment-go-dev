import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:history/domain/entities/history_document_place.dart';

/// Где документ строки «Подготовлен документ «…»» стоит в текущем плане
/// (AG-0046, D80): первый шаг с ним, документ плана без шага или нет
/// в плане. Поиск — `PlanDocumentLookup` ядра, как у «Мои подачи».
///
/// План читается по нажатию: журнал текущий план не несёт. Любой сбой
/// (`404` — плана нет, сеть, `5xx`) — S9 «из каталога»: офлайн покажет
/// сам S9.
class ResolveHistoryDocumentUseCase
    extends UseCase<HistoryDocumentPlace, ResolveHistoryDocumentParams> {
  const ResolveHistoryDocumentUseCase({required this._planRepository});

  final PlanRepository _planRepository;

  @override
  Future<HistoryDocumentPlace> makeRequest(
    ResolveHistoryDocumentParams params,
  ) async {
    final Plan plan;
    try {
      plan = await _planRepository.getPlan(caseId: params.caseId);
    } on AppFailure {
      return HistoryDocumentFromCatalog(turnId: params.currentTurnId);
    }

    final step = plan.stepWithDocument(params.templateId);
    if (step != null) {
      return HistoryDocumentInStep(
        number: step.n,
        title: step.title,
        deadline: step.deadline,
        planCreatedAt: plan.createdAt,
        turnId: plan.turnId,
      );
    }

    return plan.hasDocument(params.templateId)
        ? HistoryDocumentInPlan(
            planCreatedAt: plan.createdAt,
            turnId: plan.turnId,
          )
        : HistoryDocumentFromCatalog(turnId: plan.turnId);
  }
}

class ResolveHistoryDocumentParams extends Equatable {
  const ResolveHistoryDocumentParams({
    required this.caseId,
    required this.templateId,
    this.currentTurnId,
  });

  final String caseId;
  final String templateId;

  /// Ход текущей версии плана из журнала — для S9 «из каталога», если
  /// план не загрузился.
  final String? currentTurnId;

  @override
  List<Object?> get props => [caseId, templateId, currentTurnId];
}
