import 'dart:async';

import 'package:auth/domain/entities/password.dart';
import 'package:auth/presentation/login/bloc/login_bloc.dart';
import 'package:auth/presentation/shared/auth_email_field.dart';
import 'package:auth/presentation/shared/auth_password_field.dart';
import 'package:auth/presentation/shared/auth_scaffold.dart';
import 'package:auth/presentation/shared/auth_title.dart';
import 'package:auth/presentation/shared/auth_toast.dart';
import 'package:auth/router/login_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// S1.1 и S1.1-e (SPEC §3): две кнопки в потоке скролла, липкой панели нет.
///
/// Контроллеры полей живут здесь: блок держит значения для правил,
/// а сам текст поля — забота экрана. Ошибка пароля не стирает введённое.
class LoginView extends StatefulWidget {
  const LoginView({
    required this.router,
    this.initialEmail,
    this.isSessionExpired = false,
    super.key,
  });

  final LoginRouter router;

  /// Текст поля почты при открытии; в блок его кладёт экран.
  final String? initialEmail;

  /// Тост «Сеанс закончился» при открытии (D70).
  final bool isSessionExpired;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView>
    with AddEventStateful<LoginView, LoginBloc, LoginEvent> {
  late final TextEditingController _email = TextEditingController(
    text: widget.initialEmail,
  );
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.isSessionExpired) {
      // После кадра: тосту нужен оверлей, а экран ещё не встал.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        Toast(
          icon: AlgIcons.lock,
          text: context.locale.authLoginSessionExpired,
        ).show(context);
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _onCommand(BuildContext context, LoginCommand command) {
    final router = widget.router;

    switch (command) {
      case LoginSucceededCommand(:final resumesSession):
        router.goToHome(context, resumesSession: resumesSession);
      case LoginEmailNotVerifiedCommand(:final args):
        router.goToVerifyEmail(context, args);
      case LoginMailFailedCommand():
        unawaited(router.showMailFailed(context));
      case LoginNoticeCommand(:final notice):
        showAuthNotice(
          context,
          notice,
          serverError: context.locale.authLoginServerError,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final router = widget.router;

    return UiCommandsConsumer<LoginBloc, LoginCommand>(
      listener: _onCommand,
      child: BlocBuilder<LoginBloc, LoginState>(
        builder: (context, state) => AuthScaffold(
          header: ScreenHeader(
            title: locale.authLoginTitle,
            subtitle: locale.authLoginHeaderSubtitle,
            onLeadingTap: router.canGoBack(context)
                ? () => router.goBack(context)
                : null,
          ),
          children: <Widget>[
            AuthTitle(
              title: locale.authLoginTitle,
              subtitle: locale.authLoginSubtitle,
            ),
            // Одна группа — система предложит сохранённую пару целиком
            // и после входа спросит, сохранить ли пароль.
            AutofillGroup(
              child: Column(
                children: <Widget>[
                  AuthEmailField(
                    controller: _email,
                    readOnly: state.isSubmitting,
                    errorText: state.isEmailInvalid
                        ? locale.authEmailInvalid
                        : null,
                    onChanged: (email) => add(LoginEmailChangedEvent(email)),
                    onSubmitted: (_) => _passwordFocus.requestFocus(),
                  ),
                  const SizedBox(height: AlgLayout.screenGap),
                  AuthPasswordField(
                    controller: _password,
                    focusNode: _passwordFocus,
                    readOnly: state.isSubmitting,
                    errorText: state.hasCredentialsError
                        ? locale.authLoginInvalidCredentials
                        : null,
                    onChanged: (password) =>
                        add(LoginPasswordChangedEvent(Password(password))),
                    onSubmitted: (_) => add(const LoginSubmittedEvent()),
                  ),
                ],
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextLink(
                label: state.hasCredentialsError
                    ? locale.authLoginRestorePassword
                    : locale.authLoginForgotPassword,
                onTap: state.isSubmitting
                    ? null
                    : () =>
                          router.goToPasswordReset(context, email: _email.text),
              ),
            ),
            AppButton(
              label: locale.authLoginSubmit,
              onTap: () => add(const LoginSubmittedEvent()),
              variant: ButtonVariant.primaryGlow,
              isEnabled: state.canSubmit,
              isLoading: state.isSubmitting,
            ),
            // На S1.1-e одно продолжение и один выход (SPEC §3).
            if (!state.hasCredentialsError)
              AppButton(
                label: locale.authLoginCreateAccount,
                onTap: state.isSubmitting
                    ? null
                    : () => router.goToRegister(context),
                variant: ButtonVariant.secondary,
              ),
          ],
        ),
      ),
    );
  }
}
