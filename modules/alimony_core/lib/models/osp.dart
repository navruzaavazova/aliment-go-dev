import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'osp.g.dart';

/// Отдел судебных приставов (`Facts.enforcement.osp`), шаг S4.4.
///
/// Справочника ОСП пока нет — откуда берутся отделы и как обновляются,
/// решается с продуктом (`docs/SPEC.md` задачи, §7.1); поля заполняются руками.
@JsonSerializable(fieldRename: FieldRename.snake)
class Osp extends Equatable {
  const Osp({this.name, this.address});

  factory Osp.fromJson(Map<String, dynamic> json) => _$OspFromJson(json);

  final String? name;
  final String? address;

  Map<String, dynamic> toJson() => _$OspToJson(this);

  @override
  List<Object?> get props => [name, address];
}
