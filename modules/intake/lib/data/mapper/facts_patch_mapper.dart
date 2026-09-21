import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

/// Черновик анкеты → merge-patch по фактам (RFC 7396, D44).
///
/// Граница — **пройденный шаг**. Непройденный шаг ключей не даёт: до него
/// человек не дошёл, и сервер его полей не трогает. На пройденном уходят все
/// его поля: заполненное — значением, «не знаю», незаполненное и скрытое видом
/// назначения или статусом производства (D47) — `null`. Иначе патч не мог бы
/// стереть то, что человек убрал сам.
///
/// Пустая или пробельная строка — не заполнено. Массивы merge-patch заменяет
/// целиком, поэтому `children` пройденного шага уходит списком всегда —
/// пустой список тоже, — и только из дозаполненных карточек.
class FactsPatchMapper {
  const FactsPatchMapper();

  /// Снимок всех пройденных шагов — им создаётся дело и им же идёт каждая
  /// отправка: последний удачный запрос перекрывает все пропущенные (D45).
  FactsPatch snapshot(IntakeDraft draft) => FactsPatch({
    'schema_version': currentFactsSchemaVersion,
    for (final step in IntakeStep.values)
      if (draft.isCompleted(step)) ..._step(draft, step),
  });

  /// Патч одного шага — для правки блока из хаба S3: чужие поля он не трогает.
  /// Шаг, который ещё не пройден, ничего не даёт.
  FactsPatch stepPatch(IntakeDraft draft, IntakeStep step) =>
      FactsPatch(draft.isCompleted(step) ? _step(draft, step) : const {});

  Map<String, Object?> _step(IntakeDraft draft, IntakeStep step) =>
      switch (step) {
        IntakeStep.parties => _parties(draft.parties),
        IntakeStep.children => _children(draft.children),
        IntakeStep.writ => _writ(draft.writ),
        IntakeStep.enforcement => _enforcement(draft.enforcement),
        // Подач в черновике пока нет: форма подачи — отдельная задача.
        IntakeStep.submissions => const {},
      };

  Map<String, Object?> _parties(PartiesDraft parties) => {
    'creditor': {
      'full_name': _text(parties.creditorFullName),
      'address': _text(parties.creditorAddress),
      'phone': _text(parties.creditorPhone),
      'email': _text(parties.creditorEmail),
    },
    'debtor': {
      'full_name': _text(parties.debtorFullName),
      'birth_date': _date(parties.debtorBirthDate.valueOrNull),
      'address_registration': _text(parties.debtorAddressRegistration),
      'address_actual': _text(parties.debtorAddressActual.valueOrNull),
    },
  };

  Map<String, Object?> _children(List<ChildDraft> children) => {
    'children': children
        .map((child) => child.toChild())
        .nonNulls
        .map((child) => child.toJson())
        .toList(),
  };

  Map<String, Object?> _writ(WritDraft writ) => {
    'writ': {
      'type': writ.type?.wireValue,
      'issued_by': _text(writ.issuedBy),
      'issued_at': _date(writ.issuedAt),
      'number': _text(writ.number),
    },
    'alimony': {
      'kind': writ.alimonyKind?.wireValue,
      'share': _text(writ.share),
      'fixed_amount': writ.fixedAmount,
      'fixed_since': _date(writ.fixedSince),
    },
  };

  Map<String, Object?> _enforcement(EnforcementDraft enforcement) => {
    'enforcement': {
      'status': enforcement.status?.wireValue,
      'number': _text(enforcement.number),
      'opened_at': _date(enforcement.openedAt),
      'closed_at': _date(enforcement.closedAt),
      'osp': {
        'name': _text(enforcement.ospName),
        'address': _text(enforcement.ospAddress),
      },
      'bailiff_name': _text(enforcement.bailiffName),
      'osp_head_name': _text(enforcement.ospHeadName.valueOrNull),
    },
    'debt': {
      'amount': enforcement.debtAmount,
      'approximate': enforcement.debtApproximate,
      'has_calc_order': enforcement.hasCalcOrder?.wireValue,
    },
  };

  /// Пустая или пробельная строка — не заполнено, уходит `null`.
  static String? _text(String? value) {
    final trimmed = value?.trim();

    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String? _date(DateTime? value) =>
      value == null ? null : DateOnlyJson.formatDate(value);
}
