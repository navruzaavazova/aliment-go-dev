import 'package:alimony_core/models/enums/document_on_hand.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'bailiff_work.g.dart';

/// Работа пристава (`Facts.bailiff_work`) — поле шага S4.6.
///
/// `last_actions`, `problems`, `refusals` и `unfulfilled` пишет ход; в модели
/// их ещё нет — при разборе они теряются (см. `Facts`).
@JsonSerializable(fieldRename: FieldRename.snake)
class BailiffWork extends Equatable {
  const BailiffWork({this.documentsOnHand});

  factory BailiffWork.fromJson(Map<String, dynamic> json) =>
      _$BailiffWorkFromJson(json);

  /// Документы из материалов ИП на руках. `null` — ответа нет, пустой
  /// список — «Ничего нет»: ответ дан, модель не переспрашивает.
  @JsonKey(unknownEnumValue: DocumentOnHand.unknown)
  final List<DocumentOnHand>? documentsOnHand;

  Map<String, dynamic> toJson() => _$BailiffWorkToJson(this);

  @override
  List<Object?> get props => [documentsOnHand];
}
