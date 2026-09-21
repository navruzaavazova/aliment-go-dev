import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

/// Черновик анкеты → merge-patch по фактам (RFC 7396, D44).
///
/// Собирается руками, а не генератором: `json_serializable` не различает
/// «`null` — не знаю» и «ключа нет — не заполнял», а на этой разнице стоит
/// вся семантика фактов. Правило одно для всех полей:
/// заполнено — значение, «не знаю» — `null`, не заполнено — ключа нет.
///
/// Массивы merge-patch заменяет целиком, поэтому `children` уходит списком
/// полностью — и только из дозаполненных карточек.
class FactsPatchMapper {
  const FactsPatchMapper();

  /// Полный снимок черновика — им создаётся дело и им же идёт каждая
  /// отправка: патч идемпотентен, и последний удачный запрос перекрывает
  /// все пропущенные (D45).
  FactsPatch snapshot(IntakeDraft draft) => FactsPatch({
    'schema_version': currentFactsSchemaVersion,
    ..._parties(draft.parties),
    ..._children(draft.children),
    ..._writ(draft.writ),
    ..._enforcement(draft.enforcement),
  });

  /// Патч одного шага — для правки блока из хаба S3: чужие поля он не трогает.
  FactsPatch stepPatch(IntakeDraft draft, IntakeStep step) =>
      FactsPatch(switch (step) {
        IntakeStep.parties => _parties(draft.parties),
        IntakeStep.children => _children(draft.children),
        IntakeStep.writ => _writ(draft.writ),
        IntakeStep.enforcement => _enforcement(draft.enforcement),
        // Подач в черновике пока нет: форма подачи — отдельная задача.
        IntakeStep.submissions => const {},
      });

  Map<String, Object?> _parties(PartiesDraft parties) => _branches({
    'creditor': {
      ..._value('full_name', parties.creditorFullName),
      ..._value('address', parties.creditorAddress),
      ..._value('phone', parties.creditorPhone),
      ..._value('email', parties.creditorEmail),
    },
    'debtor': {
      ..._value('full_name', parties.debtorFullName),
      ..._field('birth_date', parties.debtorBirthDate, _date),
      ..._value('address_registration', parties.debtorAddressRegistration),
      ..._field('address_actual', parties.debtorAddressActual, _same),
    },
  });

  /// Дозаполненные карточки — списком целиком. Пустой список не отправляется:
  /// это «не дошёл до шага», а не «детей нет».
  Map<String, Object?> _children(List<ChildDraft> children) {
    final ready = children
        .map((child) => child.toChild())
        .nonNulls
        .map((child) => child.toJson())
        .toList();

    return ready.isEmpty ? const {} : {'children': ready};
  }

  Map<String, Object?> _writ(WritDraft writ) => _branches({
    'writ': {
      ..._value('type', writ.type?.wireValue),
      ..._value('issued_by', writ.issuedBy),
      ..._value('issued_at', _dateOrNull(writ.issuedAt)),
      ..._value('number', writ.number),
    },
    'alimony': {
      ..._value('kind', writ.alimonyKind?.wireValue),
      ..._value('share', writ.share),
      ..._value('fixed_amount', writ.fixedAmount),
      ..._value('fixed_since', _dateOrNull(writ.fixedSince)),
    },
  });

  Map<String, Object?> _enforcement(EnforcementDraft enforcement) => _branches({
    'enforcement': {
      ..._value('status', enforcement.status?.wireValue),
      ..._value('number', enforcement.number),
      ..._value('opened_at', _dateOrNull(enforcement.openedAt)),
      ..._value('closed_at', _dateOrNull(enforcement.closedAt)),
      ..._branches({
        'osp': {
          ..._value('name', enforcement.ospName),
          ..._value('address', enforcement.ospAddress),
        },
      }),
      ..._value('bailiff_name', enforcement.bailiffName),
      ..._field('osp_head_name', enforcement.ospHeadName, _same),
    },
    'debt': {
      ..._value('amount', enforcement.debtAmount),
      ..._value('approximate', enforcement.debtApproximate),
      ..._value('has_calc_order', enforcement.hasCalcOrder?.wireValue),
    },
  });

  /// Ветки без единого заполненного поля в патч не попадают: пустой объект
  /// merge-patch ничего не меняет, а в теле запроса только мешает.
  Map<String, Object?> _branches(Map<String, Map<String, Object?>> branches) =>
      {
        for (final branch in branches.entries)
          if (branch.value.isNotEmpty) branch.key: branch.value,
      };

  /// Заполнено — значение, не заполнено — ключа нет.
  Map<String, Object?> _value(String key, Object? value) =>
      value == null ? const {} : {key: value};

  /// Заполнено — значение, «не знаю» — `null`, не заполнено — ключа нет.
  Map<String, Object?> _field<T extends Object>(
    String key,
    FieldValue<T> field,
    Object Function(T value) encode,
  ) => switch (field) {
    FieldEmpty<T>() => const {},
    FieldUnknown<T>() => {key: null},
    FieldFilled<T>(:final value) => {key: encode(value)},
  };

  static Object _date(DateTime value) => DateOnlyJson.formatDate(value);

  static Object _same(String value) => value;

  static String? _dateOrNull(DateTime? value) =>
      value == null ? null : DateOnlyJson.formatDate(value);
}
