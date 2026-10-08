import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Какой документ открыт на S9: документ плана [templateId] по делу
/// [caseId]. Шаг — для подзаголовка «Шаг N · {название}»; `null` — документ
/// не стоит ни в одном шаге плана.
///
/// [deadline] — срок шага: число дней в плашке «Отметить» и срок ответа
/// после отметки (AG-0022). [planCreatedAt] — когда построен план: подача
/// не раньше этого дня — подача по плану, документ ПОДАН (D62); `null` —
/// ПОДАНО не показывается.
class DocumentTarget extends Equatable {
  const DocumentTarget({
    required this.caseId,
    required this.templateId,
    this.stepNumber,
    this.stepTitle,
    this.deadline,
    this.planCreatedAt,
  });

  final String caseId;
  final String templateId;
  final int? stepNumber;
  final String? stepTitle;
  final Deadline? deadline;
  final DateTime? planCreatedAt;

  @override
  List<Object?> get props => [
    caseId,
    templateId,
    stepNumber,
    stepTitle,
    deadline,
    planCreatedAt,
  ];
}
