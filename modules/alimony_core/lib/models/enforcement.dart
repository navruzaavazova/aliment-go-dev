import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/enforcement_status.dart';
import 'package:alimony_core/models/osp.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'enforcement.g.dart';

/// Исполнительное производство (`Facts.enforcement`), шаг S4.4.
///
/// Состав заполненных полей зависит от [status]: «не возбуждено» оставляет
/// только ОСП, «окончено» добавляет [closedAt] — постановление об окончании
/// нужно для жалобы.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Enforcement extends Equatable {
  const Enforcement({
    this.status,
    this.number,
    this.openedAt,
    this.closedAt,
    this.osp,
    this.bailiffName,
    this.ospHeadName,
  });

  factory Enforcement.fromJson(Map<String, dynamic> json) =>
      _$EnforcementFromJson(json);

  @JsonKey(unknownEnumValue: EnforcementStatus.unknown)
  final EnforcementStatus? status;

  /// Номер ИП — ПДн.
  final String? number;

  @DateOnlyNullableJson()
  final DateTime? openedAt;

  @DateOnlyNullableJson()
  final DateTime? closedAt;

  final Osp? osp;

  /// ПДн: имена идут только в шапку документа.
  final String? bailiffName;

  /// Необязателен, у поля есть «Не знаю»: имя нужно шапке жалобы, без него
  /// модель подставит «Начальнику <ОСП>» (S4.4).
  final String? ospHeadName;

  Map<String, dynamic> toJson() => _$EnforcementToJson(this);

  @override
  List<Object?> get props => [
    status,
    number,
    openedAt,
    closedAt,
    osp,
    bailiffName,
    ospHeadName,
  ];
}
