import 'dart:async';

import 'package:auth/domain/entities/password.dart';
import 'package:auth/presentation/register/bloc/register_bloc.dart';
import 'package:auth/presentation/shared/auth_email_field.dart';
import 'package:auth/presentation/shared/auth_password_field.dart';
import 'package:auth/presentation/shared/auth_scaffold.dart';
import 'package:auth/presentation/shared/auth_title.dart';
import 'package:auth/presentation/shared/auth_toast.dart';
import 'package:auth/router/register_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// S1.2 (SPEC §3): почта, пароль с правилами под полем, согласие, баннер
/// «зачем почта» и липкая панель с «Создать аккаунт».
class RegisterView extends StatefulWidget {
  const RegisterView({required this.router, super.key});

  final RegisterRouter router;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView>
    with AddEventStateful<RegisterView, RegisterBloc, RegisterEvent> {
  /// Правила пароля отделены от поля так же, как в пакете: 8 сверху.
  static const double _rulesGap = 8;

  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(_onEmailFocusChanged);
  }

  @override
  void dispose() {
    _emailFocus
      ..removeListener(_onEmailFocusChanged)
      ..dispose();
    _passwordFocus.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _onEmailFocusChanged() {
    if (!_emailFocus.hasFocus) add(const RegisterEmailFocusLostEvent());
  }

  void _onCommand(BuildContext context, RegisterCommand command) {
    final router = widget.router;

    switch (command) {
      case RegisterEmailRestoredCommand(:final email):
        _email.text = email;
      case RegisterCodeSentCommand(:final args):
        router.goToVerifyEmail(context, args);
      case RegisterMailFailedCommand():
        unawaited(router.showMailFailed(context));
      case RegisterNoticeCommand(:final notice):
        showAuthNotice(
          context,
          notice,
          serverError: context.locale.authRegisterServerError,
        );
    }
  }

  String? _emailErrorText(RegisterEmailError error) {
    final locale = context.locale;

    return switch (error) {
      RegisterEmailError.none => null,
      RegisterEmailError.invalid => locale.authEmailInvalid,
      RegisterEmailError.taken => locale.authRegisterEmailTaken,
    };
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final router = widget.router;

    return UiCommandsConsumer<RegisterBloc, RegisterCommand>(
      listener: _onCommand,
      child: BlocBuilder<RegisterBloc, RegisterState>(
        builder: (context, state) {
          final check = state.passwordCheck;

          return AuthScaffold(
            header: ScreenHeader(
              title: locale.authRegisterHeaderTitle,
              subtitle: locale.authRegisterHeaderSubtitle,
              onLeadingTap: () => router.close(context),
            ),
            bottomBar: StickyActionBar(
              action: AppButton(
                label: locale.authRegisterSubmit,
                onTap: () => add(const RegisterSubmittedEvent()),
                variant: ButtonVariant.primaryGlow,
                isEnabled: state.canSubmit,
                isLoading: state.isSubmitting,
              ),
              caption: locale.authRegisterHaveAccount,
              captionLink: locale.authRegisterHaveAccountLink,
              onCaptionTap: () => router.goToLogin(context),
            ),
            children: <Widget>[
              AuthTitle(
                title: locale.authRegisterTitle,
                subtitle: locale.authRegisterSubtitle,
              ),
              AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AuthEmailField(
                      controller: _email,
                      focusNode: _emailFocus,
                      readOnly: state.isSubmitting,
                      errorText: _emailErrorText(state.emailError),
                      onChanged: (email) =>
                          add(RegisterEmailChangedEvent(email)),
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    const SizedBox(height: AlgLayout.screenGap),
                    AuthPasswordField(
                      controller: _password,
                      focusNode: _passwordFocus,
                      isNew: true,
                      readOnly: state.isSubmitting,
                      // Предел контракта. Вставленный из менеджера паролей
                      // длинный пароль не режем: молча обрезанным им потом
                      // не войти — говорим прямо (⏳ дизайнер №41).
                      errorText: check.fitsMaxLength
                          ? null
                          : locale.authPasswordTooLong,
                      onChanged: (password) =>
                          add(RegisterPasswordChangedEvent(Password(password))),
                      onSubmitted: (_) => add(const RegisterSubmittedEvent()),
                    ),
                    const SizedBox(height: _rulesGap),
                    // Видны с самого начала и гаснут по мере выполнения.
                    RuleChips(
                      rules: <RuleChipItem>[
                        RuleChipItem(
                          label: locale.authPasswordRuleLength,
                          isMet: check.hasMinLength,
                        ),
                        RuleChipItem(
                          label: locale.authPasswordRuleDigit,
                          isMet: check.hasDigit,
                        ),
                        RuleChipItem(
                          label: locale.authPasswordRuleCapital,
                          isMet: check.hasCapital,
                          isRequired: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ChecklistRow(
                title: locale.authRegisterPolicyConsent,
                link: locale.authRegisterPolicyConsentLink,
                onLinkTap: () => router.openPrivacyPolicy(context),
                checked: state.isPolicyAccepted,
                onChanged: state.isSubmitting
                    ? null
                    : (isAccepted) => add(
                        RegisterPolicyToggledEvent(isAccepted: isAccepted),
                      ),
              ),
              InfoBanner(
                icon: AlgIcons.lock,
                text: locale.authRegisterWhyEmail,
                tone: BannerTone.surface,
              ),
            ],
          );
        },
      ),
    );
  }
}
