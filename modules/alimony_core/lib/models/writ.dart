import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/writ_type.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'writ.g.dart';

/// Исполнительный документ (`Facts.writ`), шаг S4.3.
@JsonSerializable(fieldRename: FieldRename.snake)
class Writ extends Equatable {
  const Writ({this.type, this.issuedBy, this.issuedAt, this.number});

  factory Writ.fromJson(Map<String, dynamic> json) => _$WritFromJson(json);

  @JsonKey(unknownEnumValue: WritType.unknown)
  final WritType? type;

  /// Название суда — ПДн, идёт только в шапку документа.
  final String? issuedBy;

  @DateOnlyNullableJson()
  final DateTime? issuedAt;

  /// Номер документа — ПДн. По формату не проверяется: у приказов и листов
  /// он разный (S4.3).
  final String? number;

  Map<String, dynamic> toJson() => _$WritToJson(this);

  @override
  List<Object?> get props => [type, issuedBy, issuedAt, number];
}
