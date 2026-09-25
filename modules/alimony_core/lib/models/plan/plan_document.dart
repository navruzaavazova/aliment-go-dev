import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'plan_document.g.dart';

/// Документ плана (`Plan.documents[]`) — дедуплицированный список для экрана
/// документов; привязка к шагам — `PlanStep.documents`.
@JsonSerializable(fieldRename: FieldRename.snake)
class PlanDocument extends Equatable {
  const PlanDocument({
    required this.templateId,
    required this.required,
    this.condition,
  });

  factory PlanDocument.fromJson(Map<String, dynamic> json) =>
      _$PlanDocumentFromJson(json);

  /// Id документа каталога (D18).
  final String templateId;

  final bool required;

  /// Когда документ нужен — «если должник работает официально».
  final String? condition;

  Map<String, dynamic> toJson() => _$PlanDocumentToJson(this);

  @override
  List<Object?> get props => [templateId, required, condition];
}
