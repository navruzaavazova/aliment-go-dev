import 'package:cases/domain/entities/case_pill_kind.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Пилюля карточки дела: подпись и тон по [CasePillKind] (D68). Минимум до
/// AG-0030; словарь статусов — ⏳ Q23.
class CasePillView extends StatelessWidget {
  const CasePillView({
    required this.kind,
    this.size = StatusPillSize.s28,
    super.key,
  });

  final CasePillKind kind;
  final StatusPillSize size;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final (label, tone) = switch (kind) {
      CasePillKind.processing => (
        locale.casesPillProcessing,
        AlgStatusTone.inProgress,
      ),
      CasePillKind.responseOverdue => (
        locale.casesPillOverdue,
        AlgStatusTone.deadEnd,
      ),
      CasePillKind.appealRunning => (
        locale.casesPillAppeal,
        AlgStatusTone.deadEnd,
      ),
      CasePillKind.stop => (locale.casesPillStop, AlgStatusTone.deadEnd),
      CasePillKind.missingData => (
        locale.casesPillMissingData,
        AlgStatusTone.needsUser,
      ),
      CasePillKind.readyToSubmit => (locale.casesPillReady, AlgStatusTone.done),
      CasePillKind.planStale => (
        locale.casesPillStale,
        AlgStatusTone.inProgress,
      ),
      CasePillKind.draft => (locale.casesPillDraft, AlgStatusTone.inProgress),
    };

    return StatusPill(label: label, tone: tone, size: size);
  }
}
