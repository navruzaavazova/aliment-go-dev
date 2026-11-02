import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:situation/domain/entities/situation_hint.dart';

part 'situation_draft.g.dart';

/// Черновик S5 одного дела: что введено и что уже уходило на сервер.
///
/// [text] — ПДн (`TurnRequest.message`, `x-pii`): живёт только в `SecureStorage`
/// и в логи не пишется.
@JsonSerializable(fieldRename: FieldRename.snake)
class SituationDraft extends Equatable {
  const SituationDraft({
    this.text = '',
    this.hints = const {},
    this.idempotencyKey,
    this.sentMessage,
  });

  factory SituationDraft.fromJson(Map<String, dynamic> json) =>
      _$SituationDraftFromJson(json);

  final String text;

  /// Неизвестная чипса (переименовали, убрали) пропускается, а не роняет
  /// разбор: иначе стирались бы черновики всех дел.
  @JsonKey(fromJson: _hintsFromJson)
  final Set<SituationHint> hints;

  /// `Idempotency-Key` последней отправки. Повтор того же [sentMessage]
  /// уходит с ним же: если ответ `202` потерялся, сервер отдаст тот же ход.
  final String? idempotencyKey;

  /// `message`, который уходил с [idempotencyKey]. Другой `message` — другой
  /// ход и новый ключ: повтор с тем же ключом сервер бы не применил.
  final String? sentMessage;

  bool get isEmpty => text.isEmpty && hints.isEmpty;

  /// Тот же черновик с новым вводом — отправка не забывается.
  SituationDraft withInput({
    required String text,
    required Set<SituationHint> hints,
  }) => SituationDraft(
    text: text,
    hints: hints,
    idempotencyKey: idempotencyKey,
    sentMessage: sentMessage,
  );

  /// Тот же ввод без памяти об отправке: следующий запрос уйдёт с новым ключом.
  SituationDraft withoutSending() => SituationDraft(text: text, hints: hints);

  Map<String, dynamic> toJson() => _$SituationDraftToJson(this);

  static Set<SituationHint> _hintsFromJson(List<Object?>? json) => {
    for (final name in json ?? const <Object?>[])
      ...SituationHint.values.where((hint) => hint.name == name),
  };

  @override
  List<Object?> get props => [text, hints, idempotencyKey, sentMessage];
}
