import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/closed_reason.dart';
import 'package:alimony_core/models/enums/enforcement_status.dart';
import 'package:alimony_core/models/enums/submission_channel.dart';
import 'package:alimony_core/models/enums/writ_lost.dart';
import 'package:alimony_core/models/enums/yes_no_unknown.dart';
import 'package:alimony_core/models/osp.dart';
import 'package:alimony_core/models/ufssp.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'enforcement.g.dart';

/// Исполнительное производство (`Facts.enforcement`): статус — первый шаг
/// анкеты, остальное — шаг S4.4 (AG-0034, D73).
///
/// Состав заполненных полей зависит от [status]:
/// - «возбуждено» — номер, дата возбуждения, пристав, ОСП, [inFsspDatabase];
/// - «окончено» — то же с [closedAt] (постановление об окончании нужно для
///   жалобы) и вопросами окончания [closedReason], [writLost],
///   [closingOrderOnHand];
/// - «не возбуждено» — ОСП и «Подача листа»: [writSent], [writChannel],
///   [writReceivedAt].
///
/// Поля чужой ветки на пройденном шаге уходят `null` (D47).
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Enforcement extends Equatable {
  const Enforcement({
    this.status,
    this.number,
    this.openedAt,
    this.closedAt,
    this.region,
    this.osp,
    this.ufssp,
    this.bailiffName,
    this.ospHeadName,
    this.inFsspDatabase,
    this.writSent,
    this.writChannel,
    this.writReceivedAt,
    this.closedReason,
    this.writLost,
    this.closingOrderOnHand,
  });

  factory Enforcement.fromJson(Map<String, dynamic> json) =>
      _$EnforcementFromJson(json);

  @JsonKey(unknownEnumValue: EnforcementStatus.unknown)
  final EnforcementStatus? status;

  /// Номер ИП — ПДн.
  final String? number;

  @DateOnlyNullableJson()
  final DateTime? openedAt;

  @DateOnlyNullableJson()
  final DateTime? closedAt;

  /// Код субъекта РФ (`RuRegions`), например `77`; уходит в модель.
  /// Необязателен до ответа клиента (⏳ Q44, Q55 К2).
  final String? region;

  final Osp? osp;

  /// ГУФССП региона — поля S9 жалобы 2-го уровня, анкета не заполняет (D65).
  final Ufssp? ufssp;

  /// ПДн: имена идут только в шапку документа.
  final String? bailiffName;

  /// Необязателен, у поля есть «Не знаю»: имя нужно шапке жалобы, без него
  /// модель подставит «Начальнику <ОСП>» (S4.4).
  final String? ospHeadName;

  /// «Проверяли на сайте ФССП?» — при возбуждённом или оконченном ИП;
  /// при «не возбуждено» — `null`.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? inFsspDatabase;

  /// «Вы уже направляли исполнительный лист в ОСП?» — при «не возбуждено».
  final bool? writSent;

  /// Каким способом направлен лист: [SubmissionChannel.inPerson] —
  /// канцелярия под штамп, [SubmissionChannel.post] — почта заказным.
  /// Только при [writSent] `true`.
  @JsonKey(unknownEnumValue: SubmissionChannel.unknown)
  final SubmissionChannel? writChannel;

  /// Дата получения листа ОСП — от неё срок возбуждения
  /// (`Deadline.from: writ_received`). Только при [writSent] `true`.
  @DateOnlyNullableJson()
  final DateTime? writReceivedAt;

  /// Основание окончания — при «окончено».
  @JsonKey(unknownEnumValue: ClosedReason.unknown)
  final ClosedReason? closedReason;

  /// «Терялся ли исполнительный лист?» — при «окончено».
  @JsonKey(unknownEnumValue: WritLost.unknown)
  final WritLost? writLost;

  /// «Есть ли на руках постановление об окончании?» — при «окончено».
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? closingOrderOnHand;

  Map<String, dynamic> toJson() => _$EnforcementToJson(this);

  @override
  List<Object?> get props => [
    status,
    number,
    openedAt,
    closedAt,
    region,
    osp,
    ufssp,
    bailiffName,
    ospHeadName,
    inFsspDatabase,
    writSent,
    writChannel,
    writReceivedAt,
    closedReason,
    writLost,
    closingOrderOnHand,
  ];
}
