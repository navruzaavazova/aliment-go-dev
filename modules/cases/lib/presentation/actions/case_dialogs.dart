import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/removal_details.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Диалоги-вопросы управления делом (SPEC AG-0031 §3–4): `true` —
/// подтвердили, иначе — отмена или «назад».
abstract final class CaseDialogs {
  /// «Удалить дело?» — плашка того, что пропадёт, и сноска о .docx.
  static Future<bool> confirmDelete(
    BuildContext context, {
    required String title,
    required RemovalDetails details,
  }) {
    final locale = context.locale;

    return _ask(
      context,
      ConfirmDialog(
        title: locale.caseDeleteTitle,
        message: locale.caseDeleteText(title),
        details: _detailsOf(locale, details),
        footnote: locale.caseDeleteFootnote,
        actionLabel: locale.caseDeleteAction,
        actionVariant: ButtonVariant.destructive,
        secondaryLabel: locale.commonCancel,
        secondaryStyle: ConfirmSecondaryStyle.cancel,
      ),
    );
  }

  /// «Удалить анкету?» — анкета без дела, без сноски (Д-107).
  static Future<bool> confirmDeleteDraft(
    BuildContext context, {
    required RemovalDetails details,
  }) {
    final locale = context.locale;

    return _ask(
      context,
      ConfirmDialog(
        title: locale.caseDeleteDraftTitle,
        message: locale.caseDeleteDraftText,
        details: _detailsOf(locale, details),
        actionLabel: locale.caseDeleteAction,
        actionVariant: ButtonVariant.destructive,
        secondaryLabel: locale.commonCancel,
        secondaryStyle: ConfirmSecondaryStyle.cancel,
      ),
    );
  }

  /// «Завершить дело?» — `primary`, не `destructive`: данные не теряются.
  static Future<bool> confirmArchive(BuildContext context) {
    final locale = context.locale;

    return _ask(
      context,
      ConfirmDialog(
        title: locale.caseArchiveTitle,
        message: locale.caseArchiveText,
        secondaryMessage: locale.caseArchiveNote,
        actionLabel: locale.caseArchiveAction,
        actionVariant: ButtonVariant.primary,
        secondaryLabel: locale.commonCancel,
        secondaryStyle: ConfirmSecondaryStyle.cancel,
      ),
    );
  }

  static Future<bool> _ask(BuildContext context, ConfirmDialog dialog) async =>
      await dialog.show(context) == ConfirmDialogAction.primary;

  /// Нулевые строки не показываются (SPEC §3).
  static Widget _detailsOf(AppLocalizations locale, RemovalDetails details) {
    final step = details.draftStep;
    final version = details.planVersion;

    return ConfirmDetailsList(
      rows: [
        if (step != null)
          (
            AlgIcons.editNote,
            locale.caseDeleteDraftRow(step, LocalIntakeDraft.stepCount),
          ),
        if (version != null)
          (AlgIcons.description, locale.caseDeletePlanVersion(version)),
        if (details.documents > 0)
          (AlgIcons.folder, locale.caseDeleteDocuments(details.documents)),
        if (details.submissions > 0)
          (
            AlgIcons.schedule,
            locale.caseDeleteSubmissions(details.submissions),
          ),
        if (details.hasHistory) (AlgIcons.history, locale.caseDeleteHistory),
      ],
    );
  }
}
