import 'package:cases/domain/entities/case_state.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Пилюля главного состояния дела (AG-0030 SPEC §1): карточка S2 и сводка
/// S3. `null` — состояния нет, пилюли нет.
abstract final class CaseStatePill {
  static Widget? of(BuildContext context, CaseState state) {
    final locale = context.locale;
    final kind = state.kind;
    if (kind == null) return null;

    if (kind == CaseStateKind.awaitingReply) {
      return WaitBadge(label: locale.casesPillWaiting);
    }

    final (label, tone) = switch (kind) {
      CaseStateKind.overdue => (locale.casesPillOverdue, AlgStatusTone.deadEnd),
      CaseStateKind.appeal => (
        switch (state.appealExit) {
          AppealExit.ruling => locale.casesPillRuling,
          AppealExit.formalReply => locale.casesPillFormalReply,
          AppealExit.refusal || null => locale.casesPillRefusal,
        },
        AlgStatusTone.deadEnd,
      ),
      CaseStateKind.stop => (locale.casesPillLawyer, AlgStatusTone.deadEnd),
      CaseStateKind.needsFields => (
        locale.casesPillMissingData,
        AlgStatusTone.needsUser,
      ),
      CaseStateKind.ready => (locale.casesPillReady, AlgStatusTone.done),
      CaseStateKind.planStale => (
        locale.casesPillStale,
        AlgStatusTone.inProgress,
      ),
      CaseStateKind.analyzing => (
        locale.casesPillProcessing,
        AlgStatusTone.inProgress,
      ),
      // Отступление от `needsUser` AG-0005: черновик не спорит со срочными.
      CaseStateKind.draft => (locale.casesPillDraft, AlgStatusTone.inProgress),
      CaseStateKind.awaitingReply => throw StateError('WaitBadge выше'),
    };

    return StatusPill(label: label, tone: tone, size: StatusPillSize.s28);
  }
}
