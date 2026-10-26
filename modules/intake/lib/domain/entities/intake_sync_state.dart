import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'intake_sync_state.g.dart';

/// Состояние отправки черновика на сервер. Принадлежит только data-слою (D45):
/// экран его не видит и затереть не может — `IntakeDraft` его не несёт.
///
/// Хранится в том же конверте `SecureStorage`, что и черновик.
@JsonSerializable(fieldRename: FieldRename.snake)
class IntakeSyncState extends Equatable {
  const IntakeSyncState({
    required this.idempotencyKey,
    this.caseId,
    this.caseTitle,
    this.createSent = false,
    this.hasPendingChanges = false,
    this.revision = 0,
    this.startedAsGuest = false,
  });

  factory IntakeSyncState.fromJson(Map<String, dynamic> json) =>
      _$IntakeSyncStateFromJson(json);

  /// Ключ `Idempotency-Key` для `POST /cases` — один на черновик: повтор
  /// с потерянным ответом отдаёт то же дело, а не второе.
  final String idempotencyKey;

  /// Дело на сервере. `null` — ещё не создано: `POST /cases` уходит
  /// при первой удачной отправке (D45).
  final String? caseId;

  /// Имя дела, как его собрал сервер (`Case.title`) — подзаголовок ситуации
  /// после анкеты (D50). Приходит вместе с [caseId]; конверты, записанные
  /// до AG-0011, его не несут — там `null`.
  final String? caseTitle;

  /// `POST /cases` с [idempotencyKey] уже уходил — сервер мог создать дело,
  /// даже если ответ до нас не дошёл. Тело повтора с тем же ключом сервер
  /// не применяет (D45), поэтому удачный повтор не снимает [hasPendingChanges]:
  /// следом уходит `PATCH` со снимком.
  ///
  /// Ставится до запроса, а не по ошибке: так повтор распознаётся и после
  /// того, как приложение убили посреди запроса.
  final bool createSent;

  /// Есть что отправить: черновик менялся после последней удачной отправки.
  final bool hasPendingChanges;

  /// Растёт на каждом сохранении шага. Ответ сервера снимает [hasPendingChanges]
  /// только для той ревизии, которую отправляли: медленный ответ не объявит
  /// отправленным шаг, сохранённый позже.
  final int revision;

  /// Отправка упиралась в отсутствие сессии, пока дела не было: анкету
  /// начали гостем (D51). Дело, созданное по такому черновику, — «перенесено
  /// из гостя», на S2 у него «ПОСЛЕДНЕЕ ИЗМЕНЁННОЕ» (D69). Конверты до
  /// AG-0030 поля не несут — `false`.
  final bool startedAsGuest;

  IntakeSyncState copyWith({
    String? caseId,
    String? caseTitle,
    bool? createSent,
    bool? hasPendingChanges,
    int? revision,
    bool? startedAsGuest,
  }) => IntakeSyncState(
    idempotencyKey: idempotencyKey,
    caseId: caseId ?? this.caseId,
    caseTitle: caseTitle ?? this.caseTitle,
    createSent: createSent ?? this.createSent,
    hasPendingChanges: hasPendingChanges ?? this.hasPendingChanges,
    revision: revision ?? this.revision,
    startedAsGuest: startedAsGuest ?? this.startedAsGuest,
  );

  Map<String, dynamic> toJson() => _$IntakeSyncStateToJson(this);

  @override
  List<Object?> get props => [
    idempotencyKey,
    caseId,
    caseTitle,
    createSent,
    hasPendingChanges,
    revision,
    startedAsGuest,
  ];
}
