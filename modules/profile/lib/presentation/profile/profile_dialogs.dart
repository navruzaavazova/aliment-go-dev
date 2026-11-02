import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:ui_kit/ui_kit.dart';

/// Диалоги профиля (SPEC AG-0032 §4–5): `true` — подтвердили, иначе —
/// отмена или «назад».
abstract final class ProfileDialogs {
  /// «Выйти из аккаунта?»: без анкеты — `primary`, данные не теряются;
  /// с анкетой без дела ([draftStep]) — плашка и `destructive`. [email]
  /// не прочиталась — текст без «Войдите снова с почтой …».
  static Future<bool> confirmLogout(
    BuildContext context, {
    String? email,
    IntakeProgress? draftStep,
  }) {
    final locale = context.locale;

    return _ask(
      context,
      draftStep == null
          ? ConfirmDialog(
              title: locale.profileLogoutTitle,
              message: email == null
                  ? locale.profileLogoutTextNoEmail
                  : locale.profileLogoutText(email),
              actionLabel: locale.profileLogout,
              actionVariant: ButtonVariant.primary,
              secondaryLabel: locale.commonCancel,
              secondaryStyle: ConfirmSecondaryStyle.cancel,
            )
          : ConfirmDialog(
              title: locale.profileLogoutTitle,
              message: locale.profileLogoutDraftText,
              details: ConfirmDetailsList(
                rows: [
                  (
                    AlgIcons.editNote,
                    locale.profileLogoutDraftRow(
                      locale.casesDraftTitle,
                      draftStep.step,
                      draftStep.total,
                    ),
                  ),
                ],
              ),
              actionLabel: locale.profileLogoutDraftAction,
              actionVariant: ButtonVariant.destructive,
              secondaryLabel: locale.commonCancel,
              secondaryStyle: ConfirmSecondaryStyle.cancel,
            ),
    );
  }

  /// «Удалить аккаунт?» — шаг 1: что пропадёт, по всем делам, включая
  /// завершённые; нулевые строки не показываются, данные о людях — всегда.
  static Future<bool> confirmDelete(
    BuildContext context, {
    required Account account,
  }) {
    final locale = context.locale;
    final counts = account.counts;

    return _ask(
      context,
      ConfirmDialog(
        title: locale.profileDeleteTitle,
        message: locale.profileDeleteText(account.email),
        details: ConfirmDetailsList(
          rows: [
            if (counts.casesTotal > 0)
              (AlgIcons.cases, locale.profileDeleteCases(counts.casesTotal)),
            if (counts.documents > 0)
              (AlgIcons.folder, locale.caseDeleteDocuments(counts.documents)),
            if (counts.submissions > 0)
              (
                AlgIcons.schedule,
                locale.caseDeleteSubmissions(counts.submissions),
              ),
            (AlgIcons.person, locale.profileDeletePersonalData),
          ],
        ),
        footnote: locale.caseDeleteFootnote,
        actionLabel: locale.profileDeleteContinue,
        actionVariant: ButtonVariant.destructive,
        secondaryLabel: locale.commonCancel,
        secondaryStyle: ConfirmSecondaryStyle.cancel,
      ),
    );
  }

  static Future<bool> _ask(BuildContext context, ConfirmDialog dialog) async =>
      await dialog.show(context) == ConfirmDialogAction.primary;
}
