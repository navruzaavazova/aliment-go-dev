import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:profile/presentation/delete_account/bloc/delete_account_bloc.dart';
import 'package:profile/router/delete_account_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Удаление аккаунта, шаг 2 (SPEC AG-0032 §5): пароль и «Удалить навсегда»
/// в липкой панели. Системная «назад» — как крестик: на S11 без вопроса,
/// а на время запроса не работает.
class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({required this.router, super.key});

  final DeleteAccountRouter router;

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView>
    with
        AddEventStateful<
          DeleteAccountView,
          DeleteAccountBloc,
          DeleteAccountEvent
        > {
  static const double _textGap = 8;
  static const double _fieldGap = 20;

  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _onCommand(BuildContext context, DeleteAccountCommand command) {
    final router = widget.router;
    final locale = context.locale;

    switch (command) {
      case DeleteAccountCloseCommand():
        router.close(context);
      case DeleteAccountOpenResetCommand(:final email):
        router.openPasswordReset(context, email: email);
      case DeleteAccountDoneCommand():
        router.toGuestHomeAfterDelete(context);
      case DeleteAccountOfflineCommand():
        Toast(
          icon: AlgIcons.emptyOffline,
          text: locale.commonNoConnection,
        ).show(context);
      case DeleteAccountFailedCommand():
        Toast(
          icon: AlgIcons.error,
          tone: ToastTone.error,
          text: locale.profileDeleteFailed,
          actionLabel: locale.commonRetry,
          onAction: () => add(const DeleteAccountSubmitted()),
        ).show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final colors = context.alg;

    return UiCommandsConsumer<DeleteAccountBloc, DeleteAccountCommand>(
      listener: _onCommand,
      child: BlocBuilder<DeleteAccountBloc, DeleteAccountState>(
        builder: (context, state) {
          final errorText = switch (state.error) {
            DeleteAccountError.none => null,
            DeleteAccountError.invalidPassword =>
              locale.profileDeleteInvalidPassword,
            DeleteAccountError.rateLimited => locale.profileDeleteRateLimited(
              state.retryMinutes,
            ),
          };

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) add(const DeleteAccountCloseTapped());
            },
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SafeArea(
                    bottom: false,
                    child: ScreenHeader(
                      title: locale.profileDeleteHeaderTitle,
                      subtitle: locale.profileDeleteHeaderStep,
                      leadingIcon: AlgIcons.close,
                      onLeadingTap: state.isSubmitting
                          ? null
                          : () => add(const DeleteAccountCloseTapped()),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: AlgLayout.scrollPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const SizedBox(height: AlgLayout.titleGapTop),
                          Semantics(
                            header: true,
                            child: Text(
                              locale.profileDeletePasswordTitle,
                              style: AlgTypography.display.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: _textGap),
                          Text(
                            locale.profileDeletePasswordText,
                            style: AlgTypography.secondary.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: _fieldGap),
                          AppTextField(
                            controller: _password,
                            label: locale.profileDeletePasswordLabel,
                            state: errorText == null
                                ? FieldState.normal
                                : FieldState.error,
                            errorText: errorText,
                            obscureText: true,
                            keyboardType: TextInputType.visiblePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const <String>[
                              AutofillHints.password,
                            ],
                            readOnly: state.isSubmitting,
                            onChanged: (value) =>
                                add(DeleteAccountPasswordChanged(value)),
                            onSubmitted: (_) =>
                                add(const DeleteAccountSubmitted()),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextLink(
                              label: locale.profileDeleteForgotPassword,
                              onTap: state.isSubmitting
                                  ? null
                                  : () =>
                                        add(const DeleteAccountForgotTapped()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  StickyActionBar(
                    action: AppButton(
                      label: locale.profileDeleteForever,
                      onTap: () => add(const DeleteAccountSubmitted()),
                      variant: ButtonVariant.destructive,
                      isEnabled: state.password.isNotEmpty,
                      isLoading: state.isSubmitting,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
