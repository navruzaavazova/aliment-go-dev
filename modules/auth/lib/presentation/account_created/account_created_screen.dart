import 'package:auth/router/account_created_router.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// S1.4 «Аккаунт готов» (SPEC §3): центрированный экран без шапки,
/// «что понадобится» и один выход — в анкету.
///
/// Точка невозврата: системная «назад» не работает (SPEC §2). Логики нет —
/// ни блока, ни DI: экран из одного файла (`code_rules/architecture.md`).
class AccountCreatedScreen extends StatelessWidget {
  const AccountCreatedScreen({required this.router, super.key});

  static const double _gap = 18;
  static const double _textGap = 8;
  static const double _circleSize = 76;
  static const double _iconSize = 36;

  final AccountCreatedRouter router;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: SafeArea(
                bottom: false,
                child: LayoutBuilder(
                  // Колонка по центру, а если не влезла (крупный шрифт) —
                  // скроллится, а не обрезается.
                  builder: (context, constraints) => SingleChildScrollView(
                    padding: AlgLayout.scrollPadding,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: _circleSize,
                            height: _circleSize,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.tintOf(colors.success),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.borderOf(colors.success),
                              ),
                            ),
                            child: Icon(
                              AlgIcons.checkCircle,
                              size: _iconSize,
                              color: colors.success,
                              fill: 1,
                            ),
                          ),
                          const SizedBox(height: _gap),
                          Semantics(
                            header: true,
                            child: Text(
                              locale.authCreatedTitle,
                              style: AlgTypography.display.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: _textGap),
                          Text(
                            locale.authCreatedText,
                            style: AlgTypography.secondary.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: _gap),
                          RequirementsCard(
                            title: locale.authCreatedRequirementsTitle,
                            items: <RequirementItem>[
                              RequirementItem(
                                icon: AlgIcons.gavel,
                                title: locale.authCreatedRequirementWrit,
                              ),
                              RequirementItem(
                                icon: AlgIcons.person,
                                title: locale.authCreatedRequirementDebtor,
                              ),
                              RequirementItem(
                                icon: AlgIcons.receipt,
                                title: locale.authCreatedRequirementCase,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            StickyActionBar(
              action: AppButton(
                label: locale.authCreatedStart,
                onTap: () => router.goToIntake(context),
                variant: ButtonVariant.primaryGlow,
                leading: AlgIcons.arrowForward,
              ),
              caption: locale.authCreatedHint,
            ),
          ],
        ),
      ),
    );
  }
}
