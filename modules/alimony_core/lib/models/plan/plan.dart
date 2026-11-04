import 'package:alimony_core/models/enums/plan_algorithm.dart';
import 'package:alimony_core/models/plan/plan_block.dart';
import 'package:alimony_core/models/plan/plan_document.dart';
import 'package:alimony_core/models/plan/plan_step.dart';
import 'package:alimony_core/models/plan/plan_warning.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'plan.g.dart';

/// Сохранённая версия плана (`Plan` контракта) — `PlanContent` модели плюс поля
/// бэкенда (D14). Приходит в `Turn.result` хода `ready`.
///
/// Поле `howto_id` шага и прочее, что экран не показывает, не разбирается.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Plan extends Equatable {
  const Plan({
    required this.id,
    required this.caseId,
    required this.turnId,
    required this.version,
    required this.createdAt,
    required this.algorithm,
    required this.summary,
    this.stale = false,
    this.missingFields = const {},
    this.assumptions = const [],
    this.warnings = const [],
    this.steps = const [],
    this.documents = const [],
    this.blocks = const [],
  });

  factory Plan.fromJson(Map<String, dynamic> json) => _$PlanFromJson(json);

  final String id;
  final String caseId;
  final String turnId;
  final int version;

  /// `facts` менялись после генерации (architecture §7.1).
  final bool stale;

  final DateTime createdAt;

  /// Недостающие обязательные поля шаблона по `template_id` — пути в `facts`.
  /// Считает бэкенд; документа нет в карте или список пуст — данных хватает.
  final Map<String, List<String>> missingFields;

  @JsonKey(unknownEnumValue: PlanAlgorithm.unknown)
  final PlanAlgorithm algorithm;

  /// Свободный текст модели (D6), как и [assumptions], `warnings[].text`
  /// и `steps[].body`.
  final String summary;

  final List<String> assumptions;
  final List<PlanWarning> warnings;
  final List<PlanStep> steps;
  final List<PlanDocument> documents;

  /// Спецблоки, которых коснулся план (D74). Блока банка здесь нет — он
  /// «не начат». У старых версий плана ключа нет — пусто.
  final List<PlanBlock> blocks;

  Map<String, dynamic> toJson() => _$PlanToJson(this);

  @override
  List<Object?> get props => [
    id,
    caseId,
    turnId,
    version,
    stale,
    createdAt,
    missingFields,
    algorithm,
    summary,
    assumptions,
    warnings,
    steps,
    documents,
    blocks,
  ];
}
