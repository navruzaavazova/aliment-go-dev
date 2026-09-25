import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'situation.g.dart';

/// Ситуация своими словами (`Facts.situation`), S5.
///
/// Разобран только [text]: S8 подставляет его в S5 по «Изменить ответ».
/// `clarifications` пишет ход с ответами, клиент их не читает — в модели их нет.
@JsonSerializable(fieldRename: FieldRename.snake)
class Situation extends Equatable {
  const Situation({this.text});

  factory Situation.fromJson(Map<String, dynamic> json) =>
      _$SituationFromJson(json);

  /// Текст последнего хода с сообщением. ПДн (`x-pii: true`): в prod-логи
  /// не пишется, в модель — только по ⏳ Q22.
  final String? text;

  Map<String, dynamic> toJson() => _$SituationToJson(this);

  @override
  List<Object?> get props => [text];
}
