part of 'login_bloc.dart';

enum LoginStatus {
  /// Ждём ввода.
  idle,

  /// Вход в полёте: поля и ссылки заблокированы, «назад» работает
  /// (⏳ дизайнер №18).
  submitting,
}

/// Состояние S1.1.
class LoginState extends Equatable {
  const LoginState({
    this.email = '',
    this.password = Password.empty,
    this.status = LoginStatus.idle,
    this.isEmailInvalid = false,
    this.hasCredentialsError = false,
  });

  /// Почта как введена.
  final String email;

  final Password password;
  final LoginStatus status;

  /// Нажали «Войти» с нераспознанным адресом.
  final bool isEmailInvalid;

  /// S1.1-e: неверная пара почта/пароль.
  final bool hasCredentialsError;

  bool get isSubmitting => status == LoginStatus.submitting;

  /// «Войти» активна при непустых полях (⏳ дизайнер №15).
  bool get canSubmit =>
      email.trim().isNotEmpty && !password.isEmpty && !isSubmitting;

  LoginState copyWith({
    String? email,
    Password? password,
    LoginStatus? status,
    bool? isEmailInvalid,
    bool? hasCredentialsError,
  }) => LoginState(
    email: email ?? this.email,
    password: password ?? this.password,
    status: status ?? this.status,
    isEmailInvalid: isEmailInvalid ?? this.isEmailInvalid,
    hasCredentialsError: hasCredentialsError ?? this.hasCredentialsError,
  );

  @override
  List<Object?> get props => <Object?>[
    email,
    password,
    status,
    isEmailInvalid,
    hasCredentialsError,
  ];
}
