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
    this.hasPendingChanges = false,
    this.revision = 0,
  });

  factory IntakeSyncState.fromJson(Map<String, dynamic> json) =>
      _$IntakeSyncStateFromJson(json);

  /// Ключ `Idempotency-Key` для `POST /cases` — один на черновик: повтор
  /// с потерянным ответом отдаёт то же дело, а не второе.
  final String idempotencyKey;

  /// Дело на сервере. `null` — ещё не создано: `POST /cases` уходит
  /// при первой удачной отправке (D45).
  final String? caseId;

  /// Есть что отправить: черновик менялся после последней удачной отправки.
  final bool hasPendingChanges;

  /// Растёт на каждом сохранении шага. Ответ сервера снимает [hasPendingChanges]
  /// только для той ревизии, которую отправляли: медленный ответ не объявит
  /// отправленным шаг, сохранённый позже.
  final int revision;

  IntakeSyncState copyWith({
    String? caseId,
    bool? hasPendingChanges,
    int? revision,
  }) => IntakeSyncState(
    idempotencyKey: idempotencyKey,
    caseId: caseId ?? this.caseId,
    hasPendingChanges: hasPendingChanges ?? this.hasPendingChanges,
    revision: revision ?? this.revision,
  );

  Map<String, dynamic> toJson() => _$IntakeSyncStateToJson(this);

  @override
  List<Object?> get props => [
    idempotencyKey,
    caseId,
    hasPendingChanges,
    revision,
  ];
}
