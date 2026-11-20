import 'package:alimony_core/models/enums/plan_phase.dart';
import 'package:alimony_core/models/enums/step_kind.dart';
import 'package:alimony_core/models/enums/step_link.dart';
import 'package:alimony_core/models/plan/deadline.dart';
import 'package:alimony_core/models/plan/plan_warning.dart';
import 'package:alimony_core/models/plan/step_alternative.dart';
import 'package:alimony_core/models/plan/step_condition.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'plan_step.g.dart';

/// Шаг плана (`Plan.steps[]`) — карточка шага на S8.
///
/// Поля спецблоков (D74) — [blockId], [warnings], [checklistId], [links],
/// [goToBlock], [alternatives], — инструкция клиента [howtoId] (D82)
/// и документы при прошедшем сроке [overdueDocuments] (D83) необязательные:
/// у старых версий плана их нет, шаг разбирается без них.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class PlanStep extends Equatable {
  const PlanStep({
    required this.n,
    required this.kind,
    required this.phase,
    required this.title,
    required this.body,
    this.documents = const [],
    this.overdueDocuments = const [],
    this.condition,
    this.deadline,
    this.howtoId,
    this.blockId,
    this.warnings = const [],
    this.checklistId,
    this.links = const [],
    this.goToBlock,
    this.alternatives = const [],
  });

  factory PlanStep.fromJson(Map<String, dynamic> json) =>
      _$PlanStepFromJson(json);

  /// Номер шага, с 1.
  final int n;

  @JsonKey(unknownEnumValue: StepKind.unknown)
  final StepKind kind;

  @JsonKey(unknownEnumValue: PlanPhase.unknown)
  final PlanPhase phase;

  final String title;

  /// Свободный текст модели, ≤ 600 символов (D6).
  final String body;

  /// Id документов каталога, которые подаются на этом шаге.
  final List<String> documents;

  /// Документы, которые S8 показывает только при прошедшем сроке шага —
  /// ходатайство о восстановлении срока у иска (AG-0047, D83). Подаются
  /// вместе с [documents]; срок не прошёл или не посчитан — их нет.
  final List<String> overdueDocuments;

  final StepCondition? condition;
  final Deadline? deadline;

  /// Инструкция клиента — id из `QuestionBank.blocks[].instructions` (D82):
  /// плашка в шаге или кнопка с шитом. Тексты — из банка, модель их не пишет;
  /// id нет в банке — шаг без инструкции.
  final String? howtoId;

  /// Шаг спецблока — метка блока на S8; у базовых шагов `null`.
  final String? blockId;

  /// Предупреждения внутри шага: `lawyer_required`, `state_fee`.
  final List<PlanWarning> warnings;

  /// Чек-лист только для чтения — id из `QuestionBank.blocks[].checklists`.
  final String? checklistId;

  /// Сайты инструкции шага, не больше двух. Незнакомый id — [StepLink.unknown],
  /// экран его пропускает.
  @JsonKey(unknownEnumValue: StepLink.unknown)
  final List<StepLink> links;

  /// Шаг перехода «Перейти к блоку …» — id блока из банка.
  final String? goToBlock;

  /// Выбор пути «или» — пусто или ровно два варианта.
  final List<StepAlternative> alternatives;

  Map<String, dynamic> toJson() => _$PlanStepToJson(this);

  @override
  List<Object?> get props => [
    n,
    kind,
    phase,
    title,
    body,
    documents,
    overdueDocuments,
    condition,
    deadline,
    howtoId,
    blockId,
    warnings,
    checklistId,
    links,
    goToBlock,
    alternatives,
  ];
}
