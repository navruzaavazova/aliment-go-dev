import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_actions_menu.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Шит «Действия с делом» (SPEC AG-0031 §1) — один на S2 и S3: пункты
/// решает `CaseActionsResolver`, здесь — иконки и подписи. Итог — выбранный
/// пункт; `null` — закрыли.
abstract final class CaseActionsSheet {
  static Future<CaseAction?> show(BuildContext context, CaseActionsMenu menu) {
    final locale = context.locale;
    final draftStep = menu.draftStep;

    return ActionMenuSheet<CaseAction>(
      title: menu.caseTitle ?? locale.caseActionsNewCase,
      message: draftStep != null
          ? locale.caseActionsDraftStep(draftStep, LocalIntakeDraft.stepCount)
          : menu.debtor,
      items: [
        for (final item in menu.items)
          ActionMenuItem<CaseAction>(
            value: item.action,
            icon: _iconOf(item.action),
            label: _labelOf(locale, item.action),
            isEnabled: item.isEnabled,
            hint: item.action == CaseAction.archive
                ? locale.caseActionsArchiveWait
                : null,
            isDestructive: item.action.isDestructive,
          ),
      ],
      closeSemanticsLabel: locale.kitA11yClose,
    ).show(context);
  }

  static IconData _iconOf(CaseAction action) => switch (action) {
    CaseAction.rename => AlgIcons.edit,
    CaseAction.archive => AlgIcons.taskAlt,
    CaseAction.restore => AlgIcons.replay,
    CaseAction.delete || CaseAction.deleteDraft => AlgIcons.delete,
  };

  static String _labelOf(AppLocalizations locale, CaseAction action) =>
      switch (action) {
        CaseAction.rename => locale.caseActionsRename,
        CaseAction.archive => locale.caseActionsArchive,
        CaseAction.restore => locale.caseActionsRestore,
        CaseAction.delete => locale.caseActionsDelete,
        CaseAction.deleteDraft => locale.caseActionsDeleteDraft,
      };
}
