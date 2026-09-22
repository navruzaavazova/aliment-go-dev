import 'package:auth/presentation/disclaimer/bloc/disclaimer_bloc.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Шит S0: дисклеймер, две отметки, «Принять и продолжить», «У меня уже
/// есть аккаунт» и подпись со ссылкой на политику (SPEC §3, S0, D51).
/// Место и вид второй кнопки — рабочие до ответа дизайнера (⏳ Q32).
///
/// Шит сам не скроллится, пока помещается; на низком экране с крупным
/// шрифтом содержимое скроллится внутри, а верх экрана ужимается
/// (⏳ дизайнер №11).
class DisclaimerSheet extends StatelessWidget {
  const DisclaimerSheet({
    required this.onAccept,
    required this.onLogin,
    required this.onPolicyTap,
    super.key,
  });

  static const double _handleWidth = 36;
  static const double _handleHeight = 4;
  static const double _handleGap = 18;
  static const double _textGap = 8;
  static const double _checksTop = 16;
  static const double _checksGap = 8;
  static const double _checksBottom = 18;

  /// Верх и низ шита сверх системной зоны: 10 · 20 · 44 в пакете,
  /// где 44 — это 34 рамки iPhone и 10 шита.
  static const double _paddingTop = 10;
  static const double _paddingBottom = 10;

  final VoidCallback onAccept;
  final VoidCallback onLogin;
  final VoidCallback onPolicyTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final locale = context.locale;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.containerLow,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.outlineVariant),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AlgShapes.radiusSheet),
          ),
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AlgShapes.screenPadding,
          _paddingTop,
          AlgShapes.screenPadding,
          _paddingBottom + context.viewPadding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: _handleWidth,
                height: _handleHeight,
                decoration: BoxDecoration(
                  color: colors.sheetHandle,
                  borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
                ),
              ),
            ),
            const SizedBox(height: _handleGap),
            Semantics(
              header: true,
              child: Text(
                locale.authDisclaimerTitle,
                style: AlgTypography.h1.copyWith(color: colors.onSurface),
              ),
            ),
            const SizedBox(height: _textGap),
            Text(
              locale.authDisclaimerText,
              style: AlgTypography.secondary.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: _checksTop),
            BlocBuilder<DisclaimerBloc, DisclaimerState>(
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ChecklistRow(
                    title: locale.authDisclaimerCheckLawyer,
                    checked: state.understandsNotLawyer,
                    onChanged: (isChecked) => _toggle(
                      context,
                      DisclaimerCheck.notLawyer,
                      isChecked: isChecked,
                    ),
                  ),
                  const SizedBox(height: _checksGap),
                  ChecklistRow(
                    title: locale.authDisclaimerCheckAdult,
                    checked: state.isAdultClaimant,
                    onChanged: (isChecked) => _toggle(
                      context,
                      DisclaimerCheck.adultClaimant,
                      isChecked: isChecked,
                    ),
                  ),
                  const SizedBox(height: _checksBottom),
                  AppButton(
                    label: locale.authDisclaimerAccept,
                    onTap: onAccept,
                    variant: ButtonVariant.primaryGlow,
                    isEnabled: state.canAccept,
                    isLoading: state.accepting == DisclaimerExit.proceed,
                  ),
                  AppButton(
                    label: locale.commonHaveAccount,
                    onTap: onLogin,
                    variant: ButtonVariant.text,
                    isEnabled: state.canAccept,
                    isLoading: state.accepting == DisclaimerExit.login,
                  ),
                ],
              ),
            ),
            LinkedText(
              text: locale.authDisclaimerPolicy,
              link: locale.authDisclaimerPolicyLink,
              onTap: onPolicyTap,
            ),
          ],
        ),
      ),
    );
  }

  static void _toggle(
    BuildContext context,
    DisclaimerCheck check, {
    required bool isChecked,
  }) => context.read<DisclaimerBloc>().add(
    DisclaimerCheckToggledEvent(check, isChecked: isChecked),
  );
}
