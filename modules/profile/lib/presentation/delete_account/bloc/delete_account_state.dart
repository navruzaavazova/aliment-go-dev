part of 'delete_account_bloc.dart';

/// Что показать под полем пароля.
enum DeleteAccountError { none, invalidPassword, rateLimited }

class DeleteAccountState extends Equatable {
  const DeleteAccountState({
    this.password = '',
    this.isSubmitting = false,
    this.error = DeleteAccountError.none,
    this.retryMinutes = 0,
  });

  /// Пароль — только в памяти блока, на диск и в лог не идёт.
  final String password;

  final bool isSubmitting;
  final DeleteAccountError error;

  /// Через сколько минут повторить — при [DeleteAccountError.rateLimited].
  final int retryMinutes;

  bool get canSubmit => password.isNotEmpty && !isSubmitting;

  DeleteAccountState copyWith({
    String? password,
    bool? isSubmitting,
    DeleteAccountError? error,
    int? retryMinutes,
  }) => DeleteAccountState(
    password: password ?? this.password,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    error: error ?? this.error,
    retryMinutes: retryMinutes ?? this.retryMinutes,
  );

  @override
  List<Object?> get props => [password, isSubmitting, error, retryMinutes];
}
