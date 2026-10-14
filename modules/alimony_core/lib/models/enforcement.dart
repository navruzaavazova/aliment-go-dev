import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/enforcement_status.dart';
import 'package:alimony_core/models/enums/yes_no_unknown.dart';
import 'package:alimony_core/models/osp.dart';
import 'package:alimony_core/models/ufssp.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'enforcement.g.dart';

/// Исполнительное производство (`Facts.enforcement`), шаг S4.4.
///
/// Состав заполненных полей зависит от [status]: «не возбуждено» оставляет
/// только ОСП, «окончено» добавляет [closedAt] — постановление об окончании
/// нужно для жалобы и [inFsspDatabase] — «проверяли на сайте ФССП».
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Enforcement extends Equatable {
  const Enforcement({
    this.status,
    this.number,
    this.openedAt,
    this.closedAt,
    this.region,
    this.osp,
    this.ufssp,
    this.bailiffName,
    this.ospHeadName,
    this.inFsspDatabase,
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

  /// Код субъекта РФ (`RuRegions`), например `77`; уходит в модель.
  /// Необязателен до ответа клиента (⏳ Q44, Q55 К2).
  final String? region;

  final Osp? osp;

  /// ГУФССП региона — поля S9 жалобы 2-го уровня, анкета не заполняет (D65).
  final Ufssp? ufssp;

  /// ПДн: имена идут только в шапку документа.
  final String? bailiffName;

  /// Необязателен, у поля есть «Не знаю»: имя нужно шапке жалобы, без него
  /// модель подставит «Начальнику <ОСП>» (S4.4).
  final String? ospHeadName;

  /// «Проверяли на сайте ФССП?» — при возбуждённом или оконченном ИП;
  /// при «не возбуждено» — `null`.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? inFsspDatabase;

  Map<String, dynamic> toJson() => _$EnforcementToJson(this);

  @override
  List<Object?> get props => [
    status,
    number,
    openedAt,
    closedAt,
    region,
    osp,
    ufssp,
    bailiffName,
    ospHeadName,
    inFsspDatabase,
  ];
}
