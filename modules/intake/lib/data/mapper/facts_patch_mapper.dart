import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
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
/// Шаги — по маршруту статуса и ответа о листе (D73, D84). Статус и ответ
/// о листе — шаг 1, остальное `enforcement` — S4.4: секция собирается одним
/// объектом из обоих. В ветке без S4.6 и подач («не возбуждено»,
/// «окончено») пройденный шаг статуса стирает их как скрытое (D47): поля
/// S4.6 — `null`, подачи — `[]`.
///
/// Секции разных шагов сливаются глубоко: `debtor_profile` пишут и S4.6,
/// и S4.4 (`known_info`, D84) — иначе зачистка S4.6 короткой ветки
/// перетёрла бы поле S4.4.
class FactsPatchMapper {
  const FactsPatchMapper();

  /// Снимок всех пройденных шагов — им создаётся дело и им же идёт каждая
  /// отправка, в том числе правка блока из S3: последний удачный запрос
  /// перекрывает все пропущенные (D45). Патча «одного шага» нет намеренно —
  /// снимок идемпотентен и покрывает и его.
  FactsPatch snapshot(IntakeDraft draft) {
    final route = draft.route;
    final isStatusCompleted = draft.isCompleted(IntakeStep.status);

    return _build([
      for (final step in route.steps)
        if (draft.isCompleted(step)) _step(draft, step),
      if (isStatusCompleted) ...[
        if (!route.contains(IntakeStep.debtor)) _debtor(const DebtorDraft()),
        if (!route.contains(IntakeStep.submissions))
          _submissions(const <Submission>[]),
      ],
    ]);
  }

  /// Анкета готового дела (D84) — один патч в конце маршрута: разница
  /// черновика правки [draft] с делом [baseline], каким оно пришло.
  ///
  /// - **Дети, S4.6 и подачи не уходят никогда**, даже если их шаги есть
  ///   в маршруте: в готовом деле это ответы хода, блоков и отметки с S9.
  ///   Правка физически не может их стереть. `debtor_profile` уходит только
  ///   с `known_info` шага S4.4.
  /// - Из шагов маршрута уходят **только изменённые поля**: нетронутое
  ///   не перезаписывается — и то, что черновик держит с потерей (рубли
  ///   с копейками, `CaseFactsDraftMapper`), тоже. Видимое поле, которое
  ///   человек очистил или отметил «Не знаю», уходит `null`; «Не знаю»
  ///   там, где в деле поля не было, — тоже ([_markUnknown], D44).
  /// - **Скрытое статусом или ответом о листе не уходит вовсе**
  ///   ([_dropHidden]): на сервере остаётся значение дела. Кроме полей
  ///   окончания (`closed_at`, `closed_reason`, `writ_lost`,
  ///   `closing_order_on_hand`): их смена статуса стирает (SPEC intake v2
  ///   §6). Правило D47 «скрытое стирается» — для анкеты нового дела.
  FactsPatch caseEdit(IntakeDraft draft, {required IntakeDraft baseline}) {
    final steps = [
      for (final step in draft.route.steps)
        if (!_neverInCaseEdit.contains(step)) step,
    ];
    Map<String, Object?> sectionsOf(IntakeDraft source) {
      final sections = <String, Object?>{};
      for (final step in steps) {
        _merge(sections, _step(source, step));
      }

      return sections;
    }

    final changes = _changes(sectionsOf(baseline), sectionsOf(draft));
    _markUnknown(changes, draft: draft, baseline: baseline, steps: steps);
    _dropHidden(changes, draft.enforcement);

    return FactsPatch(<String, Object?>{
      'schema_version': currentFactsSchemaVersion,
      ...changes,
    });
  }

  /// Шаги, которые патч правки не шлёт (D84).
  static const _neverInCaseEdit = <IntakeStep>{
    IntakeStep.children,
    IntakeStep.debtor,
    IntakeStep.submissions,
  };

  /// Поля с «Не знаю» ([FieldValue]): шаг, секция и поле фактов.
  static final _unknownFields =
      <(IntakeStep, String, String, FieldValue<Object> Function(IntakeDraft))>[
        (
          IntakeStep.parties,
          'debtor',
          'birth_date',
          (draft) => draft.parties.debtorBirthDate,
        ),
        (
          IntakeStep.parties,
          'debtor',
          'address_actual',
          (draft) => draft.parties.debtorAddressActual,
        ),
        (
          IntakeStep.enforcement,
          'enforcement',
          'osp_head_name',
          (draft) => draft.enforcement.ospHeadName,
        ),
      ];

  /// «Не знаю» там, где в деле ключа не было: обе стороны собираются
  /// в `null`, и разницы нет — а на сервере «не заполняли» должно стать
  /// «не знаю» (D44).
  static void _markUnknown(
    Map<String, Object?> changes, {
    required IntakeDraft draft,
    required IntakeDraft baseline,
    required List<IntakeStep> steps,
  }) {
    for (final (step, section, field, valueOf) in _unknownFields) {
      if (!steps.contains(step) ||
          !valueOf(baseline).isEmpty ||
          !valueOf(draft).isUnknown) {
        continue;
      }
      final fields = changes[section];
      if (fields is Map<String, Object?>) {
        fields[field] = null;
      } else {
        changes[section] = <String, Object?>{field: null};
      }
    }
  }

  /// Производство — скрыто при «не возбуждено».
  static const _proceedingFields = <String>{
    'number',
    'opened_at',
    'bailiff_name',
    'in_fssp_database',
  };

  /// ОСП с регионом и начальником — скрыты при «не возбуждено» + «да».
  static const _ospFields = <String>{'region', 'osp', 'osp_head_name'};

  /// Способ и дата подачи листа — видны только при «не возбуждено» + «да».
  static const _writDeliveryFields = <String>{
    'writ_channel',
    'writ_received_at',
  };

  /// Убирает из патча правки поля, скрытые в черновике статусом или
  /// ответом о листе (D84): производство при «не возбуждено», ОСП
  /// и `known_info` при «да», способ и дату подачи листа — кроме «да».
  /// Поля окончания остаются: смена статуса их стирает.
  static void _dropHidden(
    Map<String, Object?> changes,
    EnforcementDraft enforcement,
  ) {
    final isNotOpened = enforcement.status == EnforcementStatus.notOpened;
    final isSent = isNotOpened && (enforcement.writSent ?? false);

    _remove(changes, 'enforcement', {
      if (isNotOpened) ..._proceedingFields,
      if (isSent) ..._ospFields,
      if (!isSent) ..._writDeliveryFields,
    });
    if (!isNotOpened || isSent) {
      _remove(changes, 'debtor_profile', const {'known_info'});
    }
  }

  static void _remove(
    Map<String, Object?> changes,
    String section,
    Set<String> keys,
  ) {
    final fields = changes[section];
    if (fields is! Map<String, Object?>) return;

    fields.removeWhere((key, _) => keys.contains(key));
    if (fields.isEmpty) changes.remove(section);
  }

  /// Ключи [after], значения которых отличаются от [before]; вложенные
  /// объекты — по полям. Массивы сравниваются целиком.
  static Map<String, Object?> _changes(
    Map<String, Object?> before,
    Map<String, Object?> after,
  ) {
    final changes = <String, Object?>{};
    for (final MapEntry(:key, :value) in after.entries) {
      final previous = before[key];
      if (value is Map<String, Object?> && previous is Map<String, Object?>) {
        final nested = _changes(previous, value);
        if (nested.isNotEmpty) changes[key] = nested;
      } else if (!before.containsKey(key) || !_sameJson(previous, value)) {
        changes[key] = value;
      }
    }

    return changes;
  }

  static bool _sameJson(Object? a, Object? b) => switch ((a, b)) {
    (final Map<String, Object?> a, final Map<String, Object?> b) =>
      a.length == b.length &&
          a.entries.every(
            (entry) =>
                b.containsKey(entry.key) &&
                _sameJson(entry.value, b[entry.key]),
          ),
    (final List<Object?> a, final List<Object?> b) =>
      a.length == b.length &&
          Iterable<int>.generate(a.length)
              .every((index) => _sameJson(a[index], b[index])),
    _ => a == b,
  };

  FactsPatch _build(List<Map<String, Object?>> sections) {
    final patch = <String, Object?>{
      'schema_version': currentFactsSchemaVersion,
    };
    for (final section in sections) {
      _merge(patch, section);
    }

    return FactsPatch(patch);
  }

  /// Глубокое слияние [source] в [target]: вложенные объекты сливаются,
  /// остальное — заменяется. Массивы merge-patch заменяет целиком — и здесь.
  static void _merge(Map<String, Object?> target, Map<String, Object?> source) {
    for (final MapEntry(:key, :value) in source.entries) {
      final existing = target[key];
      if (existing is Map<String, Object?> && value is Map<String, Object?>) {
        final merged = <String, Object?>{...existing};
        _merge(merged, value);
        target[key] = merged;
      } else {
        target[key] = value;
      }
    }
  }

  Map<String, Object?> _step(IntakeDraft draft, IntakeStep step) =>
      switch (step) {
        IntakeStep.status => _status(draft.enforcement),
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

  /// Шаг 1: статус и ответ о листе (D84) — при другом статусе черновик его
  /// уже стёр, уходит `null`.
  Map<String, Object?> _status(EnforcementDraft enforcement) => {
    'enforcement': {
      'status': enforcement.status?.wireValue,
      'writ_sent': enforcement.writSent,
    },
  };

  /// S4.4 без статуса и ответа о листе — их даёт шаг статуса. Поля чужой
  /// ветки черновик уже стёр (`EnforcementDraft.withStatus`) — уходят `null`.
  ///
  /// «Не возбуждено» — без `debt`: долг в ветке не спрашивается, сервер
  /// хранит прежний (D84). `known_info` уходит при любом статусе: вне
  /// «не возбуждено» + «нет» — `null`.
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
      'writ_channel': enforcement.writChannel?.wireValue,
      'writ_received_at': _date(enforcement.writReceivedAt),
      'closed_reason': enforcement.closedReason?.wireValue,
      'writ_lost': enforcement.writLost?.wireValue,
      'closing_order_on_hand': enforcement.closingOrderOnHand?.wireValue,
    },
    if (enforcement.status != EnforcementStatus.notOpened)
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
    'debtor_profile': {'known_info': _text(enforcement.knownInfo)},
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
