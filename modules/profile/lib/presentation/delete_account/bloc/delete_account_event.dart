part of 'delete_account_bloc.dart';

sealed class DeleteAccountEvent extends BaseEvent {
  const DeleteAccountEvent();
}

final class DeleteAccountPasswordChanged extends DeleteAccountEvent {
  const DeleteAccountPasswordChanged(this.password);

  final String password;
}

/// «Удалить навсегда» или «Повторить» в тосте.
final class DeleteAccountSubmitted extends DeleteAccountEvent {
  const DeleteAccountSubmitted();
}

final class DeleteAccountCloseTapped extends DeleteAccountEvent {
  const DeleteAccountCloseTapped();
}

final class DeleteAccountForgotTapped extends DeleteAccountEvent {
  const DeleteAccountForgotTapped();
}
