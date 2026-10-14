import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'ufssp.g.dart';

/// ГУФССП региона (`Facts.enforcement.ufssp`) — адресат жалобы 2-го уровня
/// и заявления о служебной проверке (D65, ответ клиента 3).
///
/// Название подставляет бэкенд по `enforcement.region`; без региона он
/// просит его полем S9, как и адрес. В анкете не спрашивается.
/// Руководитель — `Enforcement.ufsspHeadName` контракта.
@JsonSerializable(fieldRename: FieldRename.snake)
class Ufssp extends Equatable {
  const Ufssp({this.name, this.address});

  factory Ufssp.fromJson(Map<String, dynamic> json) => _$UfsspFromJson(json);

  final String? name;
  final String? address;

  Map<String, dynamic> toJson() => _$UfsspToJson(this);

  @override
  List<Object?> get props => [name, address];
}
