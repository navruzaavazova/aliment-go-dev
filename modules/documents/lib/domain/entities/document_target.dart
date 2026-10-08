import 'package:equatable/equatable.dart';

/// Какой документ открыт на S9: документ плана [templateId] по делу
/// [caseId]. Шаг — для подзаголовка «Шаг N · {название}»; `null` — документ
/// не стоит ни в одном шаге плана.
class DocumentTarget extends Equatable {
  const DocumentTarget({
    required this.caseId,
    required this.templateId,
    this.stepNumber,
    this.stepTitle,
  });

  final String caseId;
  final String templateId;
  final int? stepNumber;
  final String? stepTitle;

  @override
  List<Object?> get props => [caseId, templateId, stepNumber, stepTitle];
}
