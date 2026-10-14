import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/works_served.dart';
import 'package:alimony_core/models/enums/yes_no_unknown.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'liability.g.dart';

/// Привлечение должника к ответственности (`Facts.liability`) — поля шага
/// S4.6.
///
/// `criminal.date`, `criminal.punishment` и `penalty_claimed` пишет ход;
/// в модели их ещё нет — при разборе они теряются (см. `Facts`).
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Liability extends Equatable {
  const Liability({this.administrative, this.criminal});

  factory Liability.fromJson(Map<String, dynamic> json) =>
      _$LiabilityFromJson(json);

  /// Ст. 5.35.1 КоАП.
  final AdministrativeLiability? administrative;

  /// Ст. 157 УК РФ.
  final CriminalLiability? criminal;

  Map<String, dynamic> toJson() => _$LiabilityToJson(this);

  @override
  List<Object?> get props => [administrative, criminal];
}

/// Административная ответственность по ст. 5.35.1 КоАП
/// (`Facts.liability.administrative`).
@JsonSerializable(fieldRename: FieldRename.snake)
class AdministrativeLiability extends Equatable {
  const AdministrativeLiability({this.status, this.date, this.worksServed});

  factory AdministrativeLiability.fromJson(Map<String, dynamic> json) =>
      _$AdministrativeLiabilityFromJson(json);

  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? status;

  /// Дата постановления — при [status] `yes`.
  @DateOnlyNullableJson()
  final DateTime? date;

  /// Отработал ли обязательные работы — при [status] `yes`.
  @JsonKey(unknownEnumValue: WorksServed.unknown)
  final WorksServed? worksServed;

  Map<String, dynamic> toJson() => _$AdministrativeLiabilityToJson(this);

  @override
  List<Object?> get props => [status, date, worksServed];
}

/// Уголовная ответственность по ст. 157 УК РФ (`Facts.liability.criminal`).
@JsonSerializable(fieldRename: FieldRename.snake)
class CriminalLiability extends Equatable {
  const CriminalLiability({this.status});

  factory CriminalLiability.fromJson(Map<String, dynamic> json) =>
      _$CriminalLiabilityFromJson(json);

  /// Анкета спрашивает только при 5.35.1 КоАП «да» (S4.6).
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? status;

  Map<String, dynamic> toJson() => _$CriminalLiabilityToJson(this);

  @override
  List<Object?> get props => [status];
}
