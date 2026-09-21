import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/alimony_kind.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'alimony.g.dart';

/// Что и в каком размере назначил суд (`Facts.alimony`), шаг S4.3.
@JsonSerializable(fieldRename: FieldRename.snake)
class Alimony extends Equatable {
  const Alimony({this.kind, this.share, this.fixedAmount, this.fixedSince});

  factory Alimony.fromJson(Map<String, dynamic> json) =>
      _$AlimonyFromJson(json);

  @JsonKey(unknownEnumValue: AlimonyKind.unknown)
  final AlimonyKind? kind;

  /// Доля от дохода строкой — «1/4», «1/3». Не enum: суд назначает любую долю
  /// (дети от разных браков, несколько взыскателей), чипы S4.3 — быстрый выбор.
  final String? share;

  /// Твёрдая сумма в месяц, ₽.
  final num? fixedAmount;

  /// С какой даты взыскивается твёрдая сумма.
  @DateOnlyNullableJson()
  final DateTime? fixedSince;

  Map<String, dynamic> toJson() => _$AlimonyToJson(this);

  @override
  List<Object?> get props => [kind, share, fixedAmount, fixedSince];
}
