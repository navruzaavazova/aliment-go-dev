import 'package:alimony_core/models/enums/deadline_from.dart';
import 'package:alimony_core/models/enums/deadline_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'deadline.g.dart';

/// Срок шага (`PlanStep.deadline`) — правило клиента 🔒; дни считает код,
/// а не модель (D13). Дату по нему считает `DeadlineResolver`.
@JsonSerializable(fieldRename: FieldRename.snake)
class Deadline extends Equatable {
  const Deadline({
    required this.kind,
    required this.value,
    required this.from,
    this.submissionTemplateId,
  });

  factory Deadline.fromJson(Map<String, dynamic> json) =>
      _$DeadlineFromJson(json);

  @JsonKey(unknownEnumValue: DeadlineKind.unknown)
  final DeadlineKind kind;

  /// Сколько дней или суток.
  final int value;

  @JsonKey(unknownEnumValue: DeadlineFrom.unknown)
  final DeadlineFrom from;

  /// Подача (`Facts.submissions[].template_id`), от которой идёт отсчёт (D54).
  /// `null` — подачи ещё нет, срок на экране относительный.
  final String? submissionTemplateId;

  Map<String, dynamic> toJson() => _$DeadlineToJson(this);

  @override
  List<Object?> get props => [kind, value, from, submissionTemplateId];
}
