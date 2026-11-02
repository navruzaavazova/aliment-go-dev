part of 'profile_bloc.dart';

sealed class ProfileCommand extends UiCommand {
  const ProfileCommand();
}

final class ProfileBackCommand extends ProfileCommand {
  const ProfileBackCommand();
}

final class ProfileOpenPolicyCommand extends ProfileCommand {
  const ProfileOpenPolicyCommand();
}

final class ProfileOpenLoginCommand extends ProfileCommand {
  const ProfileOpenLoginCommand();
}

final class ProfileOpenRegisterCommand extends ProfileCommand {
  const ProfileOpenRegisterCommand();
}

/// Диалог выхода; [draftStep] — шаг анкеты без дела (`logout-draft`),
/// `null` — обычный `logout`. [email] `null` — почта не прочиталась:
/// текст без неё.
final class ProfileConfirmLogoutCommand extends ProfileCommand {
  const ProfileConfirmLogoutCommand({this.email, this.draftStep});

  final String? email;
  final IntakeProgress? draftStep;
}

/// Вышли: на вход с почтой.
final class ProfileLoggedOutCommand extends ProfileCommand {
  const ProfileLoggedOutCommand(this.email);

  final String? email;
}

/// Удаление, шаг 1: диалог с числами [account].
final class ProfileConfirmDeleteCommand extends ProfileCommand {
  const ProfileConfirmDeleteCommand(this.account);

  final Account account;
}

final class ProfileOpenDeleteConfirmCommand extends ProfileCommand {
  const ProfileOpenDeleteConfirmCommand(this.email);

  final String email;
}

/// `/me` не загрузился — шаг 1 не открывается: тост «Нет сети».
final class ProfileOfflineCommand extends ProfileCommand {
  const ProfileOfflineCommand();
}
