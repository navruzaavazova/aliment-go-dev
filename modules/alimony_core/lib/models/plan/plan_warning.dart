import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'plan_warning.g.dart';

/// Предупреждение плана (`Plan.warnings[]`) — слой «предупреждения» на S8.
@JsonSerializable(fieldRename: FieldRename.snake)
class PlanWarning extends Equatable {
  const PlanWarning({required this.code, required this.text});

  factory PlanWarning.fromJson(Map<String, dynamic> json) =>
      _$PlanWarningFromJson(json);

  /// Код из перечня (architecture §7.7 п. 2): `no_gosuslugi`, `lawyer_recommended`…
  /// Строкой, а не enum: перечень открытый, экран его не разбирает.
  final String code;

  /// Свободный текст модели — один из четырёх разрешённых (D6).
  final String text;

  Map<String, dynamic> toJson() => _$PlanWarningToJson(this);

  @override
  List<Object?> get props => [code, text];
}
