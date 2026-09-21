import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:json_annotation/json_annotation.dart';

part 'intake_draft.g.dart';

/// Черновик анкеты — то, что человек уже заполнил, и где он остановился.
///
/// Живёт локально в `SecureStorage` (ФИО, адреса и дети — ПДн), пишется раз
/// в шаг и переживает перезапуск. На сервер уходят только факты: [caseId],
/// [step] и [hasPendingChanges] — свойства устройства, не дела (D45).
///
/// Черновик — не факты: у полей с «Не знаю» здесь три состояния, а `Facts`
/// различает только значение и `null` (D44).
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class IntakeDraft extends Equatable {
  const IntakeDraft({
    this.caseId,
    this.step = IntakeStep.parties,
    this.hasPendingChanges = false,
    this.parties = const PartiesDraft(),
    this.children = const [],
    this.writ = const WritDraft(),
    this.enforcement = const EnforcementDraft(),
  });

  factory IntakeDraft.fromJson(Map<String, dynamic> json) =>
      _$IntakeDraftFromJson(json);

  /// Дело на сервере. `null` — дело ещё не создано: анкета стартует локально,
  /// `POST /cases` уходит при первой удачной отправке (D45).
  final String? caseId;

  /// Где человек остановился — сюда он вернётся после перезапуска.
  @JsonKey(unknownEnumValue: IntakeStep.parties)
  final IntakeStep step;

  /// Есть что отправить: прошлая отправка не дошла. Ретрай — на следующем
  /// шаге, на выходе из анкеты и на старте приложения.
  final bool hasPendingChanges;

  final PartiesDraft parties;
  final List<ChildDraft> children;
  final WritDraft writ;
  final EnforcementDraft enforcement;

  /// Шаг 5 в этой задаче проходится пустым: список подач и форма подачи —
  /// отдельная задача, до неё в черновике подач нет.
  IntakeDraft copyWith({
    String? caseId,
    IntakeStep? step,
    bool? hasPendingChanges,
    PartiesDraft? parties,
    List<ChildDraft>? children,
    WritDraft? writ,
    EnforcementDraft? enforcement,
  }) => IntakeDraft(
    caseId: caseId ?? this.caseId,
    step: step ?? this.step,
    hasPendingChanges: hasPendingChanges ?? this.hasPendingChanges,
    parties: parties ?? this.parties,
    children: children ?? this.children,
    writ: writ ?? this.writ,
    enforcement: enforcement ?? this.enforcement,
  );

  Map<String, dynamic> toJson() => _$IntakeDraftToJson(this);

  @override
  List<Object?> get props => [
    caseId,
    step,
    hasPendingChanges,
    parties,
    children,
    writ,
    enforcement,
  ];
}
