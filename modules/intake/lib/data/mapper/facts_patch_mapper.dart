import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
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
/// стереть то, что человек убрал сам. У ответов-чипов S4.4 и S4.6 «не знаю» —
/// своё значение `unknown`, `null` у них — только «ответа нет».
///
/// Пустая или пробельная строка — не заполнено. Массивы merge-patch заменяет
/// целиком, поэтому `children` и `submissions` пройденного шага уходят
/// списком всегда — пустой список тоже; дети — только из дозаполненных
/// карточек.
///
/// Шаги — по маршруту статуса (D73). Статус — шаг 1, остальное
/// `enforcement` — S4.4: секция собирается одним объектом из обоих.
/// В ветке без S4.6 и подач («не возбуждено», «окончено») пройденный шаг
/// статуса стирает их как скрытое (D47): поля S4.6 — `null`, подачи — `[]`.
class FactsPatchMapper {
  const FactsPatchMapper();

  /// Снимок всех пройденных шагов — им создаётся дело и им же идёт каждая
  /// отправка, в том числе правка блока из S3: последний удачный запрос
  /// перекрывает все пропущенные (D45). Патча «одного шага» нет намеренно —
  /// снимок идемпотентен и покрывает и его.
  FactsPatch snapshot(IntakeDraft draft) {
    final route = draft.route;
    final isStatusCompleted = draft.isCompleted(IntakeStep.status);
    final patch = <String, Object?>{
      'schema_version': currentFactsSchemaVersion,
      for (final step in route.steps)
        if (draft.isCompleted(step) && step != IntakeStep.status)
          ..._step(draft, step),
      if (isStatusCompleted) ...{
        if (!route.contains(IntakeStep.debtor)) ..._debtor(const DebtorDraft()),
        if (!route.contains(IntakeStep.submissions))
          ..._submissions(const <Submission>[]),
      },
    };

    if (isStatusCompleted) {
      patch['enforcement'] = <String, Object?>{
        'status': draft.enforcement.status?.wireValue,
        ...?patch['enforcement'] as Map<String, Object?>?,
      };
    }

    return FactsPatch(patch);
  }

  Map<String, Object?> _step(IntakeDraft draft, IntakeStep step) =>
      switch (step) {
        // Статус — в секции `enforcement`, собирает её [snapshot].
        IntakeStep.status => const <String, Object?>{},
        IntakeStep.parties => _parties(draft.parties),
        IntakeStep.children => _children(draft.children),
        IntakeStep.writ => _writ(draft.writ),
        IntakeStep.enforcement => _enforcement(draft.enforcement),
        IntakeStep.debtor => _debtor(draft.debtor),
        IntakeStep.submissions => _submissions(draft.submissions),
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

  /// Подачи в черновике уже проверены формой S4.5b — уходят как есть.
  Map<String, Object?> _submissions(List<Submission> submissions) => {
    'submissions': submissions
        .map((submission) => submission.toJson())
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

  /// S4.4 без статуса — его даёт шаг статуса. Поля чужой ветки черновик
  /// уже стёр (`EnforcementDraft.withStatus`) — уходят `null`.
  Map<String, Object?> _enforcement(EnforcementDraft enforcement) => {
    'enforcement': {
      'number': _text(enforcement.number),
      'opened_at': _date(enforcement.openedAt),
      'closed_at': _date(enforcement.closedAt),
      'region': enforcement.region,
      'osp': {
        'name': _text(enforcement.ospName),
        'address': _text(enforcement.ospAddress),
      },
      'bailiff_name': _text(enforcement.bailiffName),
      'osp_head_name': _text(enforcement.ospHeadName.valueOrNull),
      'in_fssp_database': enforcement.inFsspDatabase?.wireValue,
      'writ_sent': enforcement.writSent,
      'writ_channel': enforcement.writChannel?.wireValue,
      'writ_received_at': _date(enforcement.writReceivedAt),
      'closed_reason': enforcement.closedReason?.wireValue,
      'writ_lost': enforcement.writLost?.wireValue,
      'closing_order_on_hand': enforcement.closingOrderOnHand?.wireValue,
    },
    'debt': {
      'amount': enforcement.debtAmount,
      'approximate': enforcement.debtApproximate,
      // «По сегодня» — `to: null`; merge-patch (RFC 7396) ключ снимет,
      // и в деле `to` не будет — для `Period` это то же «по сегодня».
      'period': enforcement.debtPeriod?.toJson(),
      'has_calc_order': enforcement.hasCalcOrder?.wireValue,
      'calc_date': _date(enforcement.calcDate),
      'calc_requested': enforcement.calcRequested?.wireValue,
    },
  };

  /// S4.6: из трёх веток уходят только поля шага — остальные ключи
  /// `debtor_profile`, `liability` и `bailiff_work` пишет ход, и патч их
  /// не трогает. «Ничего нет» у документов на руках — пустой список.
  ///
  /// Запасное `unknown` (значение, которого контракт этой версии не знает)
  /// в патч не уходит. Известное следствие: список из одних таких значений
  /// уйдёт пустым — у документов это «Ничего нет». Достижимо только при
  /// откате версии приложения поверх черновика новой — не обрабатываем.
  Map<String, Object?> _debtor(DebtorDraft debtor) => {
    'debtor_profile': {
      'wanted': debtor.wanted?.wireValue,
      'hiding_signs': debtor.hidingSigns?.wireValue,
      'employment': debtor.employment?.wireValue,
      'has_property': debtor.hasProperty?.wireValue,
      'new_marriage': debtor.newMarriage?.wireValue,
      'spouse_property': debtor.spouseProperty?.wireValue,
      'spouse_property_kinds': debtor.spousePropertyKinds
          ?.map((kind) => kind.wireValue)
          .nonNulls
          .toList(),
      'drives_car': debtor.drivesCar?.wireValue,
    },
    'liability': {
      'administrative': {
        'status': debtor.administrativeStatus?.wireValue,
        'date': _date(debtor.administrativeDate),
        'works_served': debtor.worksServed?.wireValue,
      },
      'criminal': {'status': debtor.criminalStatus?.wireValue},
    },
    'bailiff_work': {
      'documents_on_hand': debtor.documentsOnHand
          ?.map((document) => document.wireValue)
          .nonNulls
          .toList(),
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
