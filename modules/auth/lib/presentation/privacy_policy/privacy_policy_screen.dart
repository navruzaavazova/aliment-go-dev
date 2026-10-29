import 'package:auth/domain/entities/consent.dart';
import 'package:auth/presentation/shared/auth_scaffold.dart';
import 'package:auth/router/privacy_policy_router.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Политика конфиденциальности (AG-0032 SPEC §6, D71): текст встроен
/// в приложение и открывается без сети. Шапка липкая, разделы — в скролле.
///
/// Без BLoC и DI: экран ничего не загружает. Текст — каркас разделов
/// из макета до текста клиента (⏳ Q26).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({required this.router, super.key});

  final PrivacyPolicyRouter router;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final edition = AppDateFormat.dayMonthYear(
      privacyPolicyEdition,
      Localizations.localeOf(context),
    );

    return AuthScaffold(
      header: ScreenHeader(
        title: locale.policyTitle,
        subtitle: locale.policyEdition(edition),
        onLeadingTap: () => router.back(context),
      ),
      children: <Widget>[
        _Section(title: locale.policyDataTitle, text: locale.policyDataText),
        _Section(
          title: locale.policyPurposeTitle,
          text: locale.policyPurposeText,
        ),
        _Section(
          title: locale.policyStorageTitle,
          text: locale.policyStorageText,
        ),
        _Section(
          title: locale.policyDeletionTitle,
          text: locale.policyDeletionText,
        ),
        _Section(
          title: locale.policyContactsTitle,
          text: locale.policyContactsText,
        ),
      ],
    );
  }
}

/// Раздел: заголовок `rowStrong`, абзац `row` `onSurfaceVariant` (SPEC §6).
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.text});

  static const double _gap = 6;

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            title,
            style: AlgTypography.rowStrong.copyWith(color: colors.onSurface),
          ),
        ),
        const SizedBox(height: _gap),
        Text(
          text,
          style: AlgTypography.row.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
