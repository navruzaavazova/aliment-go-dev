import 'package:alimony_core/models/enums/employment.dart';
import 'package:alimony_core/models/enums/has_property.dart';
import 'package:alimony_core/models/enums/hiding_signs.dart';
import 'package:alimony_core/models/enums/spouse_property_kind.dart';
import 'package:alimony_core/models/enums/yes_no_unknown.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'debtor_profile.g.dart';

/// Что известно о должнике (`Facts.debtor_profile`) — поля шага S4.6
/// и [knownInfo] «Подачи листа» (AG-0048).
///
/// Остальные поля ветки (`is_entrepreneur`, `declared_income`, `abroad`
/// и другие) пишет ход; в модели их ещё нет — при разборе они теряются, как
/// и ветки, которых анкета не касается (см. `Facts`). ПДн в ветке — только
/// [knownInfo] (`x-pii`): в модель он не уходит, остальные поля уходят.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class DebtorProfile extends Equatable {
  const DebtorProfile({
    this.wanted,
    this.hidingSigns,
    this.employment,
    this.hasProperty,
    this.newMarriage,
    this.spouseProperty,
    this.spousePropertyKinds,
    this.drivesCar,
    this.knownInfo,
  });

  factory DebtorProfile.fromJson(Map<String, dynamic> json) =>
      _$DebtorProfileFromJson(json);

  /// В официальном розыске.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? wanted;

  /// Признаки сокрытия — при [wanted] `no` или `unknown`.
  @JsonKey(unknownEnumValue: HidingSigns.unknown)
  final HidingSigns? hidingSigns;

  @JsonKey(unknownEnumValue: Employment.unknown)
  final Employment? employment;

  @JsonKey(unknownEnumValue: HasProperty.unknown)
  final HasProperty? hasProperty;

  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? newMarriage;

  /// Есть ли имущество на супругу — при [newMarriage] `yes`.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? spouseProperty;

  /// Виды имущества на супругу — при [spouseProperty] `yes`, необязательно:
  /// `null` — ничего не отмечено.
  @JsonKey(unknownEnumValue: SpousePropertyKind.unknown)
  final List<SpousePropertyKind>? spousePropertyKinds;

  /// Управляет ли транспортным средством (водительские права).
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? drivesCar;

  /// «Что известно о работе и имуществе» — свободный текст до 500 символов
  /// (К-34, D84): только при «не возбуждено» и листе, ещё не направленном
  /// в ОСП. **ПДн** (`x-pii`, ⏳ Q22) — в модель не уходит, в логи не пишется.
  final String? knownInfo;

  Map<String, dynamic> toJson() => _$DebtorProfileToJson(this);

  @override
  List<Object?> get props => [
    wanted,
    hidingSigns,
    employment,
    hasProperty,
    newMarriage,
    spouseProperty,
    spousePropertyKinds,
    drivesCar,
    knownInfo,
  ];
}
