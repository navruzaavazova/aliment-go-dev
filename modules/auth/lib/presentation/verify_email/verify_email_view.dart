import 'dart:async';

import 'package:auth/presentation/shared/auth_scaffold.dart';
import 'package:auth/presentation/shared/auth_title.dart';
import 'package:auth/presentation/shared/auth_toast.dart';
import 'package:auth/presentation/verify_email/bloc/verify_email_bloc.dart';
import 'package:auth/presentation/verify_email/widgets/code_status.dart';
import 'package:auth/router/verify_email_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// S1.3 и S1.3-e (SPEC §3): код из письма, статус под полем, «Подтвердить»
/// в липкой панели.
///
/// Контроллер и фокус поля живут здесь: блок командует «очистить», а сам
/// текст поля — забота экрана.
class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({required this.router, super.key});

  final VerifyEmailRouter router;

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView>
    with AddEventStateful<VerifyEmailView, VerifyEmailBloc, VerifyEmailEvent> {
  final TextEditingController _code = TextEditingController();
  final FocusNode _codeFocus = FocusNode();

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _onCommand(BuildContext context, VerifyEmailCommand command) {
    final router = widget.router;
    final locale = context.locale;

    switch (command) {
      case EmailVerifiedCommand():
        router.goToAccountCreated(context);
      case CodeResetCommand(:final focus):
        _code.clear();
        if (focus) _codeFocus.requestFocus();
      case CodeMailFailedCommand():
        unawaited(router.showMailFailed(context));
      case VerifyNoticeCommand(:final notice):
        showAuthNotice(
          context,
          notice,
          serverError: locale.authVerifyServerError,
        );
      case ResendNoticeCommand(:final notice):
        showAuthNotice(
          context,
          notice,
          serverError: locale.authResendServerError,
        );
    }
  }

  /// «Отправили шестизначный код на **адрес**.» — адрес начертанием 600
  /// (SPEC §3): `chip` — тот же кегль 13, что у пояснения, и вес 600.
  List<InlineSpan> _subtitle(String email) {
    final text = context.locale.authVerifySubtitle(email);
    final start = text.indexOf(email);
    if (start < 0) return <InlineSpan>[TextSpan(text: text)];

    return <InlineSpan>[
      TextSpan(text: text.substring(0, start)),
      TextSpan(
        text: email,
        style: AlgTypography.chip.copyWith(color: context.alg.onSurface),
      ),
      TextSpan(text: text.substring(start + email.length)),
    ];
  }

  static FieldState _fieldState(VerifyEmailState state) {
    if (state.isLocked) return FieldState.disabled;

    return state.hasError ? FieldState.error : FieldState.normal;
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final router = widget.router;

    return UiCommandsConsumer<VerifyEmailBloc, VerifyEmailCommand>(
      listener: _onCommand,
      child: BlocBuilder<VerifyEmailBloc, VerifyEmailState>(
        builder: (context, state) => AuthScaffold(
          header: ScreenHeader(
            title: locale.authRegisterHeaderTitle,
            subtitle: locale.authRegisterHeaderSubtitle,
            onLeadingTap: () => router.close(context),
          ),
          bottomBar: StickyActionBar(
            // В пакете — `primary`: главное действие S1.3 почти всегда
            // выключено или в загрузке, и на вид они совпадают. Кит держит
            // один вид главного действия панели — `primaryGlow`.
            action: AppButton(
              label: locale.authVerifySubmit,
              onTap: () => add(const VerifySubmittedEvent()),
              variant: ButtonVariant.primaryGlow,
              isEnabled: state.canSubmit,
              isLoading: state.isVerifying,
            ),
          ),
          children: <Widget>[
            AuthTitle(
              title: locale.authVerifyTitle,
              subtitleSpans: _subtitle(state.email.value),
            ),
            OtpField(
              controller: _code,
              focusNode: _codeFocus,
              state: _fieldState(state),
              readOnly: state.isVerifying,
              autofocus: true,
              onChanged: (code) => add(VerifyCodeChangedEvent(code)),
              onCompleted: (_) => add(const VerifyCodeCompletedEvent()),
            ),
            CodeStatus(
              state: state,
              onResend: () => add(const VerifyResendRequestedEvent()),
            ),
          ],
        ),
      ),
    );
  }
}
