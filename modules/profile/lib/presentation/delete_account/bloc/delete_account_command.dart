part of 'delete_account_bloc.dart';

sealed class DeleteAccountCommand extends UiCommand {
  const DeleteAccountCommand();
}

final class DeleteAccountCloseCommand extends DeleteAccountCommand {
  const DeleteAccountCloseCommand();
}

final class DeleteAccountOpenResetCommand extends DeleteAccountCommand {
  const DeleteAccountOpenResetCommand(this.email);

  final String email;
}

/// `204`: аккаунт удалён и забыт на устройстве.
final class DeleteAccountDoneCommand extends DeleteAccountCommand {
  const DeleteAccountDoneCommand();
}

final class DeleteAccountOfflineCommand extends DeleteAccountCommand {
  const DeleteAccountOfflineCommand();
}

/// 5xx и прочее: тост с «Повторить».
final class DeleteAccountFailedCommand extends DeleteAccountCommand {
  const DeleteAccountFailedCommand();
}
