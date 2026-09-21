import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'writ_draft.g.dart';

/// Шаг S4.3 — исполнительный документ и назначенный размер алиментов.
///
/// В фактах это две ветки, `writ` и `alimony`, но спрашиваются они на одном
/// экране — и патч шага собирается по обеим сразу.
///
/// `mixed_variant` анкета не заполняет: экран собирает доли и сумму, а какой
/// из вариантов контракта это значит — ⏳ Q29. Поле остаётся `null`, и модель
/// спросит о нём на S7 штатным путём.
@JsonSerializable(fieldRename: FieldRename.snake)
class WritDraft extends Equatable {
  const WritDraft({
    this.type,
    this.issuedBy,
    this.issuedAt,
    this.number,
    this.alimonyKind,
    this.share,
    this.fixedAmount,
    this.fixedSince,
  });

  factory WritDraft.fromJson(Map<String, dynamic> json) =>
      _$WritDraftFromJson(json);

  /// Подписи на экране — «Исполнительный лист» и «Судебный приказ»,
  /// значения контракта — решение и приказ. Расхождение — ⏳ Q28.
  @JsonKey(unknownEnumValue: WritType.unknown)
  final WritType? type;

  final String? issuedBy;

  @DateOnlyNullableJson()
  final DateTime? issuedAt;

  final String? number;

  @JsonKey(unknownEnumValue: AlimonyKind.unknown)
  final AlimonyKind? alimonyKind;

  /// Доля от дохода строкой: чипы 1/6 · 1/4 · 1/3 · 1/2 — быстрый выбор,
  /// но суд назначает любую долю.
  final String? share;

  /// Твёрдая сумма в месяц, целые рубли.
  final int? fixedAmount;

  @DateOnlyNullableJson()
  final DateTime? fixedSince;

  /// Выбор вида назначения: поля, которых при нём нет на экране, стираются
  /// в самом черновике (D47) — на пройденном шаге они уйдут `null`.
  ///
  /// Реквизиты документа (вид, кем выдан, дата, номер) от вида назначения
  /// не зависят. При «Смешанно» SPEC не спрашивает дату начала взыскания —
  /// нужна ли она, ⏳ Q29.
  WritDraft withKind(AlimonyKind kind) => WritDraft(
    type: type,
    issuedBy: issuedBy,
    issuedAt: issuedAt,
    number: number,
    alimonyKind: kind,
    share: switch (kind) {
      AlimonyKind.fixed => null,
      AlimonyKind.share || AlimonyKind.mixed || AlimonyKind.unknown => share,
    },
    fixedAmount: switch (kind) {
      AlimonyKind.share => null,
      AlimonyKind.fixed ||
      AlimonyKind.mixed ||
      AlimonyKind.unknown => fixedAmount,
    },
    fixedSince: switch (kind) {
      AlimonyKind.share || AlimonyKind.mixed => null,
      AlimonyKind.fixed || AlimonyKind.unknown => fixedSince,
    },
  );

  Map<String, dynamic> toJson() => _$WritDraftToJson(this);

  @override
  List<Object?> get props => [
    type,
    issuedBy,
    issuedAt,
    number,
    alimonyKind,
    share,
    fixedAmount,
    fixedSince,
  ];
}
