import 'package:alimony_core/json/date_only_json.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'child.g.dart';

/// Ребёнок, на которого взыскиваются алименты (`Facts.children[]`), шаг S4.2.
///
/// Оба поля обязательны по контракту. Возраст и «несовершеннолетний» не хранятся:
/// они считаются от [birthDate] на дату показа — `domain/child_age.dart`.
@JsonSerializable(fieldRename: FieldRename.snake)
class Child extends Equatable {
  const Child({required this.fullName, required this.birthDate});

  factory Child.fromJson(Map<String, dynamic> json) => _$ChildFromJson(json);

  final String fullName;

  @DateOnlyJson()
  final DateTime birthDate;

  Map<String, dynamic> toJson() => _$ChildToJson(this);

  @override
  List<Object?> get props => [fullName, birthDate];
}
