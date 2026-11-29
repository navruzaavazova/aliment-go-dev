import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'step_condition.g.dart';

/// Условие шага (`PlanStep.condition`): шаг группы «ЕСЛИ» на S8.
@JsonSerializable(fieldRename: FieldRename.snake)
class StepCondition extends Equatable {
  const StepCondition({required this.text, this.dependsOnStep});

  factory StepCondition.fromJson(Map<String, dynamic> json) =>
      _$StepConditionFromJson(json);

  /// «прошло 13 рабочих дней без ответа или получена отписка».
  final String text;

  /// Номер шага (`PlanStep.n`), от которого зависит условие.
  final int? dependsOnStep;

  Map<String, dynamic> toJson() => _$StepConditionToJson(this);

  @override
  List<Object?> get props => [text, dependsOnStep];
}
