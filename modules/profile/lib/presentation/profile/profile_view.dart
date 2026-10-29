import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/widgets.dart';
import 'package:flutter/material.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:profile/domain/entities/profile_data.dart';
import 'package:profile/presentation/profile/bloc/profile_bloc.dart';
import 'package:profile/presentation/profile/profile_dialogs.dart';
import 'package:profile/router/profile_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Профиль S11 и S11-guest (SPEC AG-0032 §2–3): кто вошёл, О ПРИЛОЖЕНИИ,
/// у аккаунта — АККАУНТ и удаление отдельной карточкой. Группы ПОМОЩЬ нет:
/// экран юриста — отдельная задача (⏳ Q40).
class ProfileView extends StatelessWidget {
  const ProfileView({required this.router, super.key});

  static const double _deleteGap = 8;

  final ProfileRouter router;

  Future<void> _onCommand(BuildContext context, ProfileCommand command) async {
    final bloc = context.read<ProfileBloc>();

    switch (command) {
      case ProfileBackCommand():
        router.back(context);
      case ProfileOpenPolicyCommand():
        router.openPolicy(context);
      case ProfileOpenLoginCommand():
        router.openLogin(context);
      case ProfileOpenRegisterCommand():
        router.openRegister(context);
      case ProfileConfirmLogoutCommand(:final email, :final draftStep):
        final isConfirmed = await ProfileDialogs.confirmLogout(
          context,
          email: email,
          draftStep: draftStep,
        );
        if (isConfirmed && !bloc.isClosed) {
          bloc.add(const ProfileLogoutConfirmed());
        }
      case ProfileLoggedOutCommand(:final email):
        router.toLoginAfterLogout(context, email: email);
      case ProfileConfirmDeleteCommand(:final account):
        final isConfirmed = await ProfileDialogs.confirmDelete(
          context,
          account: account,
        );
        if (isConfirmed && !bloc.isClosed) {
          bloc.add(const ProfileDeleteContinued());
        }
      case ProfileOpenDeleteConfirmCommand(:final email):
        router.openDeleteConfirm(context, email: email);
      case ProfileOfflineCommand():
        Toast(
          icon: AlgIcons.emptyOffline,
          text: context.locale.commonNoConnection,
        ).show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ProfileBloc>();
    final locale = context.locale;

    return UiCommandsConsumer<ProfileBloc, ProfileCommand>(
      listener: (context, command) => unawaited(_onCommand(context, command)),
      child: OnReturn(
        onReturn: () => bloc.add(const ProfileRefreshed()),
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: ScreenHeader(
                  title: locale.profileTitle,
                  onLeadingTap: () => bloc.add(const ProfileBackTapped()),
                ),
              ),
              Expanded(
                child: BlocBuilder<ProfileBloc, ProfileState>(
                  builder: (context, state) {
                    final data = state.data;
                    if (data == null) return const SizedBox.shrink();

                    return SingleChildScrollView(
                      padding: AlgLayout.scrollPadding.copyWith(
                        bottom:
                            AlgLayout.screenGap +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ...switch (data) {
                            GuestProfile() => <Widget>[
                              _GuestHeader(onEvent: bloc.add),
                              const SizedBox(height: AlgLayout.screenGap),
                            ],
                            // Почта не прочиталась и `/me` не ответил —
                            // карточки нет: пустой заголовок хуже.
                            AccountProfile(email: null) => const <Widget>[],
                            AccountProfile(:final email?) => <Widget>[
                              _AccountHeader(
                                email: email,
                                account: data.account,
                              ),
                              const SizedBox(height: AlgLayout.screenGap),
                            ],
                          },
                          _AboutGroup(state: state, onEvent: bloc.add),
                          if (data is AccountProfile) ...<Widget>[
                            const SizedBox(height: AlgLayout.screenGap),
                            SettingsGroup(
                              title: locale.profileAccountGroup,
                              rows: <SettingsRow>[
                                SettingsRow(
                                  icon: AlgIcons.logout,
                                  title: locale.profileLogout,
                                  tone: SettingsRowTone.accent,
                                  onTap: state.isLeaving
                                      ? null
                                      : () => bloc.add(
                                          const ProfileLogoutTapped(),
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(height: _deleteGap),
                            SettingsGroup(
                              rows: <SettingsRow>[
                                SettingsRow(
                                  icon: AlgIcons.delete,
                                  title: locale.profileDeleteAccount,
                                  tone: SettingsRowTone.error,
                                  onTap: state.isLeaving
                                      ? null
                                      : () => bloc.add(
                                          const ProfileDeleteTapped(),
                                        ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// S11-guest: карточка гостя, зачем аккаунт и две кнопки (SPEC §3).
class _GuestHeader extends StatelessWidget {
  const _GuestHeader({required this.onEvent});

  final ValueChanged<ProfileEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final colors = context.alg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AccountCard(
          title: locale.profileGuestTitle,
          subtitle: locale.profileGuestSubtitle,
          variant: AccountCardVariant.guest,
        ),
        const SizedBox(height: AlgLayout.screenGap),
        Text(
          locale.profileGuestText,
          style: AlgTypography.body.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: AlgLayout.screenGap),
        AppButton(
          label: locale.profileGuestRegister,
          onTap: () => onEvent(const ProfileRegisterTapped()),
          variant: ButtonVariant.primaryGlow,
          size: ButtonSize.md50,
        ),
        AppButton(
          label: locale.profileGuestLogin,
          onTap: () => onEvent(const ProfileLoginTapped()),
          variant: ButtonVariant.text,
          size: ButtonSize.sm46,
        ),
      ],
    );
  }
}

/// Карточка аккаунта: подпись «Аккаунт с {D} · {N} дел»; без `/me` — без
/// подписи, при нуле дел в работе — без «· N дел».
class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.email, required this.account});

  final String email;
  final Account? account;

  @override
  Widget build(BuildContext context) => AccountCard(
    title: email,
    subtitle: switch (account) {
      null => null,
      final Account account => _since(context, account),
    },
  );

  static String _since(BuildContext context, Account account) {
    final locale = context.locale;
    final date = AppDateFormat.dayMonthYear(
      account.createdAt,
      Localizations.localeOf(context),
    );
    final active = account.counts.casesActive;

    return active > 0
        ? locale.profileAccountSinceCases(date, active)
        : locale.profileAccountSince(date);
  }
}

class _AboutGroup extends StatelessWidget {
  const _AboutGroup({required this.state, required this.onEvent});

  final ProfileState state;
  final ValueChanged<ProfileEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final info = state.appInfo;

    return SettingsGroup(
      title: locale.profileAboutGroup,
      rows: <SettingsRow>[
        SettingsRow(
          icon: AlgIcons.shieldPerson,
          title: locale.policyTitle,
          hasChevron: true,
          onTap: () => onEvent(const ProfilePolicyTapped()),
        ),
        SettingsRow(
          icon: AlgIcons.info,
          title: locale.profileVersion,
          value: info == null
              ? null
              : locale.profileVersionValue(info.version, info.build),
        ),
      ],
    );
  }
}
