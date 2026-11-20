import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'debtor_draft.g.dart';

/// Шаг S4.6 — «О должнике» (ветки `debtor_profile`, `liability`
/// и `bailiff_work` фактов): вопросы группы 1 клиента «задавать всегда» (D64).
///
/// Обязательных полей нет. У ответа три состояния (D44): значение, «не знаю»
/// (`unknown` — модель не спрашивает) и `null` — ответа нет, модель уточнит
/// на S7.
///
/// Зависимый вопрос открывается ответом на предыдущий; скрытое стирается
/// в самом черновике (D47). Условия — геттеры `shows*`: по ним и экран рисует
/// вопросы, и [_DebtorAnswers.build] стирает ответы:
/// - [hidingSigns] — при [wanted] «нет» и «не знаю»;
/// - [spouseProperty] — при [newMarriage] «да», [spousePropertyKinds] — при
///   [spouseProperty] «да»;
/// - [administrativeDate], [worksServed] и [criminalStatus] — при
///   [administrativeStatus] «да».
@JsonSerializable(fieldRename: FieldRename.snake)
class DebtorDraft extends Equatable {
  const DebtorDraft({
    this.wanted,
    this.hidingSigns,
    this.employment,
    this.hasProperty,
    this.newMarriage,
    this.spouseProperty,
    this.spousePropertyKinds,
    this.drivesCar,
    this.administrativeStatus,
    this.administrativeDate,
    this.worksServed,
    this.criminalStatus,
    this.documentsOnHand,
  });

  factory DebtorDraft.fromJson(Map<String, dynamic> json) =>
      _$DebtorDraftFromJson(json);

  /// В официальном розыске.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? wanted;

  @JsonKey(unknownEnumValue: HidingSigns.unknown)
  final HidingSigns? hidingSigns;

  @JsonKey(unknownEnumValue: Employment.unknown)
  final Employment? employment;

  @JsonKey(unknownEnumValue: HasProperty.unknown)
  final HasProperty? hasProperty;

  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? newMarriage;

  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? spouseProperty;

  /// Виды имущества на супругу в порядке списка клиента. Необязательны:
  /// `null` — ничего не отмечено, пустого списка не бывает.
  @JsonKey(unknownEnumValue: SpousePropertyKind.unknown)
  final List<SpousePropertyKind>? spousePropertyKinds;

  /// Управляет ли транспортным средством (водительские права).
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? drivesCar;

  /// Привлекался ли по ст. 5.35.1 КоАП.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? administrativeStatus;

  /// Дата постановления по ст. 5.35.1 КоАП.
  @DateOnlyNullableJson()
  final DateTime? administrativeDate;

  /// «Отработал / Не отработал / Не знаю» (К-36 б). Черновик до AG-0048
  /// мог хранить «Частично» (`partial`) и «Не назначали» (`not_assigned`) —
  /// их больше нет, 6.2 открывается пустым ([_worksServedFromJson]).
  @JsonKey(fromJson: _worksServedFromJson, toJson: _worksServedToJson)
  final WorksServed? worksServed;

  /// Привлекался ли по ст. 157 УК РФ.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? criminalStatus;

  /// Документы из материалов ИП на руках в порядке списка клиента.
  /// `null` — ответа нет, пустой список — «Ничего нет»: ответ дан, модель
  /// не переспрашивает.
  @JsonKey(unknownEnumValue: DocumentOnHand.unknown)
  final List<DocumentOnHand>? documentsOnHand;

  /// Признаки сокрытия спрашиваются, когда розыска нет или о нём не знают.
  bool get showsHidingSigns =>
      wanted == YesNoUnknown.no || wanted == YesNoUnknown.unknown;

  bool get showsSpouseProperty => newMarriage == YesNoUnknown.yes;

  bool get showsSpouseKinds =>
      showsSpouseProperty && spouseProperty == YesNoUnknown.yes;

  /// Дата постановления, обязательные работы и 157 УК.
  bool get showsAdministrativeDetails =>
      administrativeStatus == YesNoUnknown.yes;

  /// Отмечено «Ничего нет».
  bool get hasNoDocuments => documentsOnHand?.isEmpty ?? false;

  DebtorDraft withWanted(YesNoUnknown? value) =>
      (_edit()..wanted = value).build();

  DebtorDraft withHidingSigns(HidingSigns? value) =>
      (_edit()..hidingSigns = value).build();

  DebtorDraft withEmployment(Employment? value) =>
      (_edit()..employment = value).build();

  DebtorDraft withHasProperty(HasProperty? value) =>
      (_edit()..hasProperty = value).build();

  DebtorDraft withNewMarriage(YesNoUnknown? value) =>
      (_edit()..newMarriage = value).build();

  DebtorDraft withSpouseProperty(YesNoUnknown? value) =>
      (_edit()..spouseProperty = value).build();

  /// Отметить или снять вид имущества супруги; сняли последний — `null`.
  DebtorDraft toggleSpousePropertyKind(SpousePropertyKind kind) {
    final kinds = _toggled(
      spousePropertyKinds,
      kind,
      SpousePropertyKind.values,
    );

    return (_edit()..spousePropertyKinds = kinds.isEmpty ? null : kinds)
        .build();
  }

  DebtorDraft withDrivesCar(YesNoUnknown? value) =>
      (_edit()..drivesCar = value).build();

  DebtorDraft withAdministrative(YesNoUnknown? value) =>
      (_edit()..administrativeStatus = value).build();

  DebtorDraft withAdministrativeDate(DateTime? value) =>
      (_edit()..administrativeDate = value).build();

  DebtorDraft withWorksServed(WorksServed? value) =>
      (_edit()..worksServed = value).build();

  DebtorDraft withCriminal(YesNoUnknown? value) =>
      (_edit()..criminalStatus = value).build();

  /// Отметить или снять документ. Отметка снимает «Ничего нет»; сняли
  /// последний документ — ответа снова нет (`null`), а не «Ничего нет».
  DebtorDraft toggleDocument(DocumentOnHand document) {
    final documents = _toggled(
      documentsOnHand,
      document,
      DocumentOnHand.values,
    );

    return (_edit()..documentsOnHand = documents.isEmpty ? null : documents)
        .build();
  }

  /// «Ничего нет»: отметка снимает документы (`[]`), снятие — ответа нет.
  DebtorDraft withNoDocuments({required bool isNone}) =>
      (_edit()..documentsOnHand = isNone ? const [] : null).build();

  Map<String, dynamic> toJson() => _$DebtorDraftToJson(this);

  /// Незнакомое значение — ответа нет, а не «не знаю»: «Частично» и «Не
  /// назначали» не то же, что «Не знаю», модель уточнит на S7 (D84).
  static WorksServed? _worksServedFromJson(Object? json) =>
      WorksServed.values.where((value) => value.wireValue == json).firstOrNull;

  static String? _worksServedToJson(WorksServed? value) => value?.wireValue;

  _DebtorAnswers _edit() => _DebtorAnswers(this);

  /// Список с переключённым [item] в порядке [order] — порядке показа.
  static List<T> _toggled<T>(List<T>? current, T item, List<T> order) {
    final next = {...?current};
    if (!next.remove(item)) next.add(item);

    return order.where(next.contains).toList();
  }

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
    administrativeStatus,
    administrativeDate,
    worksServed,
    criminalStatus,
    documentsOnHand,
  ];
}

/// Правка одного ответа [DebtorDraft]: копия полей, которую собирает
/// [build]. Не `copyWith`: ответ снимается в `null`, а `copyWith` не отличит
/// «снять» от «не менять».
class _DebtorAnswers {
  _DebtorAnswers(DebtorDraft draft)
    : wanted = draft.wanted,
      hidingSigns = draft.hidingSigns,
      employment = draft.employment,
      hasProperty = draft.hasProperty,
      newMarriage = draft.newMarriage,
      spouseProperty = draft.spouseProperty,
      spousePropertyKinds = draft.spousePropertyKinds,
      drivesCar = draft.drivesCar,
      administrativeStatus = draft.administrativeStatus,
      administrativeDate = draft.administrativeDate,
      worksServed = draft.worksServed,
      criminalStatus = draft.criminalStatus,
      documentsOnHand = draft.documentsOnHand;

  YesNoUnknown? wanted;
  HidingSigns? hidingSigns;
  Employment? employment;
  HasProperty? hasProperty;
  YesNoUnknown? newMarriage;
  YesNoUnknown? spouseProperty;
  List<SpousePropertyKind>? spousePropertyKinds;
  YesNoUnknown? drivesCar;
  YesNoUnknown? administrativeStatus;
  DateTime? administrativeDate;
  WorksServed? worksServed;
  YesNoUnknown? criminalStatus;
  List<DocumentOnHand>? documentsOnHand;

  /// Черновик без скрытого ветвлением (D47). Что скрыто, решают геттеры
  /// `shows*` самого черновика — те же, по которым экран рисует вопросы:
  /// сначала поля собираются как есть, затем по ним стирается скрытое.
  /// Второго списка условий здесь нет.
  DebtorDraft build() {
    final raw = DebtorDraft(
      wanted: wanted,
      hidingSigns: hidingSigns,
      employment: employment,
      hasProperty: hasProperty,
      newMarriage: newMarriage,
      spouseProperty: spouseProperty,
      spousePropertyKinds: spousePropertyKinds,
      drivesCar: drivesCar,
      administrativeStatus: administrativeStatus,
      administrativeDate: administrativeDate,
      worksServed: worksServed,
      criminalStatus: criminalStatus,
      documentsOnHand: documentsOnHand,
    );
    final showsDetails = raw.showsAdministrativeDetails;

    return DebtorDraft(
      wanted: wanted,
      hidingSigns: raw.showsHidingSigns ? hidingSigns : null,
      employment: employment,
      hasProperty: hasProperty,
      newMarriage: newMarriage,
      spouseProperty: raw.showsSpouseProperty ? spouseProperty : null,
      spousePropertyKinds: raw.showsSpouseKinds ? spousePropertyKinds : null,
      drivesCar: drivesCar,
      administrativeStatus: administrativeStatus,
      administrativeDate: showsDetails ? administrativeDate : null,
      worksServed: showsDetails ? worksServed : null,
      criminalStatus: showsDetails ? criminalStatus : null,
      documentsOnHand: documentsOnHand,
    );
  }
}
