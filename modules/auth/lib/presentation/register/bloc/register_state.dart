part of 'register_bloc.dart';

enum RegisterStatus { idle, submitting }

/// Что не так с почтой — под полем.
enum RegisterEmailError {
  none,

  /// Адрес не распознан (SPEC §5).
  invalid,

  /// На почту уже есть аккаунт (SPEC §5).
  taken,
}

/// Состояние S1.2.
class RegisterState extends Equatable {
  const RegisterState({
    this.email = '',
    this.password = Password.empty,
    this.isPolicyAccepted = false,
    this.status = RegisterStatus.idle,
    this.emailError = RegisterEmailError.none,
  });

  final String email;
  final Password password;

  /// Согласие — условие кнопки; в API не уходит (⏳ Q26).
  final bool isPolicyAccepted;

  final RegisterStatus status;
  final RegisterEmailError emailError;

  bool get isSubmitting => status == RegisterStatus.submitting;

  bool get isEmailValid => Email.isValid(email);

  /// Что из правил пароля выполнено — для пилюль под полем.
  PasswordCheck get passwordCheck => password.check;

  /// Валидная почта, обязательные правила пароля и согласие (SPEC §3, S1.2);
  /// после «почта занята» — только когда адрес изменили.
  bool get canSubmit =>
      isEmailValid &&
      passwordCheck.isAcceptable &&
      isPolicyAccepted &&
      emailError != RegisterEmailError.taken &&
      !isSubmitting;

  RegisterState copyWith({
    String? email,
    Password? password,
    bool? isPolicyAccepted,
    RegisterStatus? status,
    RegisterEmailError? emailError,
  }) => RegisterState(
    email: email ?? this.email,
    password: password ?? this.password,
    isPolicyAccepted: isPolicyAccepted ?? this.isPolicyAccepted,
    status: status ?? this.status,
    emailError: emailError ?? this.emailError,
  );

  @override
  List<Object?> get props => <Object?>[
    email,
    password,
    isPolicyAccepted,
    status,
    emailError,
  ];
}
