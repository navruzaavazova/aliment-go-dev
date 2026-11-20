import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';

/// Факты готового дела → черновик анкеты (анкета готового дела, D84).
///
/// Обратное `FactsPatchMapper`: поля шагов анкеты — как есть, указатель
/// и пройденные шаги не трогаются (их ставит `LoadCaseEditDraftUseCase`).
/// У полей с «Не знаю» ([FieldValue]) три состояния, а `Facts` различает
/// только значение и `null` — третье берётся из [RawFacts]: ключ есть
/// со значением `null` — «не знаю» ([FieldUnknown]), ключа нет — не
/// заполняли ([FieldEmpty]).
///
/// Суммы ([WritDraft.fixedAmount], [EnforcementDraft.debtAmount]) черновик
/// держит в целых рублях — дробная сумма дела показывается округлённой.
/// Патч правки её не перезапишет: он шлёт только изменённое относительно
/// дела (`FactsPatchMapper.caseEdit`), а долг не стирает вовсе.
///
/// **ПДн:** на выходе ФИО, адреса, реквизиты листа — черновик живёт
/// только в памяти правки и в логи не пишется.
class CaseFactsDraftMapper {
  const CaseFactsDraftMapper();

  IntakeDraft toDraft(Facts facts, RawFacts raw) => IntakeDraft(
    parties: _parties(facts, raw),
    children: [
      for (final child in facts.children)
        ChildDraft(fullName: child.fullName, birthDate: child.birthDate),
    ],
    writ: _writ(facts),
    enforcement: _enforcement(facts, raw),
    debtor: _debtor(facts),
    submissions: facts.submissions,
  );

  PartiesDraft _parties(Facts facts, RawFacts raw) {
    final creditor = facts.creditor ?? const Creditor();
    final debtor = facts.debtor ?? const Debtor();

    return PartiesDraft(
      creditorFullName: creditor.fullName,
      creditorAddress: creditor.address,
      creditorPhone: creditor.phone,
      creditorEmail: creditor.email,
      debtorFullName: debtor.fullName,
      debtorBirthDate: _field(debtor.birthDate, raw.at('debtor.birth_date')),
      debtorAddressRegistration: debtor.addressRegistration,
      debtorAddressActual: _field(
        debtor.addressActual,
        raw.at('debtor.address_actual'),
      ),
    );
  }

  WritDraft _writ(Facts facts) {
    final writ = facts.writ ?? const Writ();
    final alimony = facts.alimony ?? const Alimony();

    return WritDraft(
      type: writ.type,
      issuedBy: writ.issuedBy,
      issuedAt: writ.issuedAt,
      number: writ.number,
      alimonyKind: alimony.kind,
      share: alimony.share,
      fixedAmount: alimony.fixedAmount?.round(),
      fixedSince: alimony.fixedSince,
    );
  }

  EnforcementDraft _enforcement(Facts facts, RawFacts raw) {
    final enforcement = facts.enforcement ?? const Enforcement();
    final osp = enforcement.osp ?? const Osp();
    final debt = facts.debt ?? const Debt();
    final period = debt.period;

    return EnforcementDraft(
      status: enforcement.status,
      number: enforcement.number,
      openedAt: enforcement.openedAt,
      closedAt: enforcement.closedAt,
      inFsspDatabase: enforcement.inFsspDatabase,
      region: enforcement.region,
      ospName: osp.name,
      ospAddress: osp.address,
      bailiffName: enforcement.bailiffName,
      ospHeadName: _field(
        enforcement.ospHeadName,
        raw.at('enforcement.osp_head_name'),
      ),
      debtAmount: debt.amount?.round(),
      debtApproximate: debt.approximate,
      debtPeriodFrom: period?.from,
      debtPeriodTo: period?.to,
      debtPeriodToToday: period != null && period.to == null,
      hasCalcOrder: debt.hasCalcOrder,
      calcDate: debt.calcDate,
      calcRequested: debt.calcRequested,
      writSent: enforcement.writSent,
      writChannel: enforcement.writChannel,
      writReceivedAt: enforcement.writReceivedAt,
      closedReason: enforcement.closedReason,
      writLost: enforcement.writLost,
      closingOrderOnHand: enforcement.closingOrderOnHand,
      knownInfo: facts.debtorProfile?.knownInfo,
    );
  }

  DebtorDraft _debtor(Facts facts) {
    final profile = facts.debtorProfile ?? const DebtorProfile();
    final liability = facts.liability ?? const Liability();
    final administrative =
        liability.administrative ?? const AdministrativeLiability();

    return DebtorDraft(
      wanted: profile.wanted,
      hidingSigns: profile.hidingSigns,
      employment: profile.employment,
      hasProperty: profile.hasProperty,
      newMarriage: profile.newMarriage,
      spouseProperty: profile.spouseProperty,
      spousePropertyKinds: profile.spousePropertyKinds,
      drivesCar: profile.drivesCar,
      administrativeStatus: administrative.status,
      administrativeDate: administrative.date,
      worksServed: administrative.worksServed,
      criminalStatus: liability.criminal?.status,
      documentsOnHand: facts.bailiffWork?.documentsOnHand,
    );
  }

  /// Значение есть — заполнено; ключ есть без значения — «не знаю»;
  /// ключа нет — не заполняли.
  static FieldValue<T> _field<T extends Object>(T? value, FactLookup raw) =>
      switch ((value, raw)) {
        (final T value?, _) => FieldFilled<T>(value),
        (null, FactPresent()) => FieldUnknown<T>(),
        (null, FactAbsent()) => FieldEmpty<T>(),
      };
}
