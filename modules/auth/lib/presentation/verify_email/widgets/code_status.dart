import 'package:auth/presentation/verify_email/bloc/verify_email_bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Что под полем кода (SPEC §3, S1.3 и S1.3-e):
///
/// - ошибки нет: идёт отсчёт — «Отправить снова можно через мм:сс» и
///   выключенная ссылка; кончился — ссылка активна (⏳ дизайнер №21);
/// - код не подошёл или устарел: строка ошибки; отсчёт идёт — он же
///   с выключенной ссылкой (⏳ №22), кончился — кнопка `secondary sm46`;
/// - блокировка: строка «новый код через N мин», повтор выключен
///   до конца паузы (⏳ №23); пауза кончилась — кнопка повтора.
class CodeStatus extends StatelessWidget {
  const CodeStatus({required this.state, required this.onResend, super.key});

  /// Строки статуса стоят плотно, как в пакете: 4.
  static const double _gap = 4;

  final VerifyEmailState state;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final resend = state.canResend ? onResend : null;
    final countdown = state.isResendCountingDown
        ? <Widget>[
            _Timer(left: state.resendLeft),
            TextLink(label: locale.authVerifyResend, onTap: null),
          ]
        : null;

    final List<Widget> lines;
    if (state.isLocked && state.isLockCountingDown) {
      lines = <Widget>[
        _ErrorLine(text: locale.authVerifyCodeLocked(state.lockMinutesLeft)),
        TextLink(label: locale.authVerifyResend, onTap: null),
      ];
    } else if (state.hasError || state.isLocked) {
      lines = <Widget>[
        if (_errorText(context) case final error?) _ErrorLine(text: error),
        ...?countdown,
        if (countdown == null)
          AppButton(
            label: locale.authVerifyResend,
            onTap: resend,
            variant: ButtonVariant.secondary,
            size: ButtonSize.sm46,
            expanded: false,
            isLoading: state.isResending,
          ),
      ];
    } else {
      lines =
          countdown ??
          <Widget>[TextLink(label: locale.authVerifyResend, onTap: resend)];
    }

    return Column(children: lines.divider(const SizedBox(height: _gap)));
  }

  String? _errorText(BuildContext context) {
    final locale = context.locale;

    return switch (state.codeError) {
      CodeError.none => null,
      CodeError.invalid => locale.authVerifyCodeInvalid,
      CodeError.expired => locale.authVerifyCodeExpired,
    };
  }
}

/// «Отправить снова можно через 00:42» — отсчёт раз в секунду.
class _Timer extends StatelessWidget {
  const _Timer({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) => Text(
    context.locale.authVerifyResendIn(left.printDurationMMss()),
    textAlign: TextAlign.center,
    style: AlgTypography.caption.copyWith(color: context.alg.onSurfaceMuted),
  );
}

/// Строка ошибки под полем: скринридер объявляет её сам — она появляется
/// после проверки, а фокус остаётся в поле.
class _ErrorLine extends StatelessWidget {
  const _ErrorLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AlgTypography.hint.copyWith(color: context.alg.error),
    ),
  );
}
