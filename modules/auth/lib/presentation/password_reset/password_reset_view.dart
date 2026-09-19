import 'dart:async';

import 'package:auth/presentation/password_reset/bloc/password_reset_bloc.dart';
import 'package:auth/presentation/shared/auth_dialogs.dart';
import 'package:auth/presentation/shared/auth_email_field.dart';
import 'package:auth/presentation/shared/auth_scaffold.dart';
import 'package:auth/presentation/shared/auth_title.dart';
import 'package:auth/presentation/shared/auth_toast.dart';
import 'package:auth/router/password_reset_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// S1.5 (SPEC §3): одно поле почты и «Отправить ссылку»; результат —
/// диалогом роутера.
class PasswordResetView extends StatefulWidget {
  const PasswordResetView({required this.router, super.key});

  final PasswordResetRouter router;

  @override
  State<PasswordResetView> createState() => _PasswordResetViewState();
}

class _PasswordResetViewState extends State<PasswordResetView>
    with
        AddEventStateful<
          PasswordResetView,
          PasswordResetBloc,
          PasswordResetEvent
        > {
  /// Стартовое значение — из блока: почта с входа.
  late final TextEditingController _email = TextEditingController(
    text: context.read<PasswordResetBloc>().state.email,
  );
  final FocusNode _emailFocus = FocusNode();

  @override
  void dispose() {
    _email.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  void _onCommand(BuildContext context, PasswordResetCommand command) {
    final router = widget.router;

    switch (command) {
      case LinkSentCommand(:final email):
        unawaited(router.showLinkSent(context, email: email));
      case ResetMailFailedCommand():
        unawaited(_showMailFailed(context));
      case ResetNoticeCommand(:final notice):
        showAuthNotice(
          context,
          notice,
          serverError: context.locale.authResetServerError,
        );
    }
  }

  /// «Попробовать ещё раз» закрывает диалог и возвращает фокус в поле
  /// (SPEC §3, S1.5-err).
  Future<void> _showMailFailed(BuildContext context) async {
    final choice = await widget.router.showMailFailed(context);
    if (!mounted || choice != MailFailedChoice.retry) return;

    _emailFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final router = widget.router;

    return UiCommandsConsumer<PasswordResetBloc, PasswordResetCommand>(
      listener: _onCommand,
      child: BlocBuilder<PasswordResetBloc, PasswordResetState>(
        builder: (context, state) => AuthScaffold(
          header: ScreenHeader(
            title: locale.authResetHeaderTitle,
            subtitle: locale.authResetHeaderSubtitle,
            onLeadingTap: () => router.close(context),
          ),
          bottomBar: StickyActionBar(
            action: AppButton(
              label: locale.authResetSubmit,
              onTap: () => add(const PasswordResetSubmittedEvent()),
              variant: ButtonVariant.primaryGlow,
              isEnabled: state.canSubmit,
              isLoading: state.isSending,
            ),
            // Кнопка выключена на паузу с сервера — без отсчёта это выглядело
            // бы поломкой; текст — тот же, что у повтора кода (⏳ №33).
            caption: state.isCountingDown
                ? locale.authVerifyResendIn(state.retryLeft.printDurationMMss())
                : null,
          ),
          children: <Widget>[
            AuthTitle(
              title: locale.authResetTitle,
              subtitle: locale.authResetSubtitle,
            ),
            AuthEmailField(
              controller: _email,
              focusNode: _emailFocus,
              readOnly: state.isSending,
              errorText: state.isEmailInvalid ? locale.authEmailInvalid : null,
              textInputAction: TextInputAction.done,
              onChanged: (email) => add(PasswordResetEmailChangedEvent(email)),
              onSubmitted: (_) => add(const PasswordResetSubmittedEvent()),
            ),
          ],
        ),
      ),
    );
  }
}
