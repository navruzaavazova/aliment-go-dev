part of 'register_bloc.dart';

sealed class RegisterEvent extends BaseEvent {
  const RegisterEvent();
}

/// Экран показан — подставить почту из черновика.
final class RegisterStartedEvent extends RegisterEvent {
  const RegisterStartedEvent();
}

final class RegisterEmailChangedEvent extends RegisterEvent {
  const RegisterEmailChangedEvent(this.email);

  final String email;

  @override
  List<Object?> get props => <Object?>[email];
}

/// Фокус ушёл из поля почты — время сказать, что адрес не распознан.
final class RegisterEmailFocusLostEvent extends RegisterEvent {
  const RegisterEmailFocusLostEvent();
}

final class RegisterPasswordChangedEvent extends RegisterEvent {
  const RegisterPasswordChangedEvent(this.password);

  final Password password;

  @override
  List<Object?> get props => <Object?>[password];
}

/// Отметка «Согласен с политикой и обработкой данных».
final class RegisterPolicyToggledEvent extends RegisterEvent {
  const RegisterPolicyToggledEvent({required this.isAccepted});

  final bool isAccepted;

  @override
  List<Object?> get props => <Object?>[isAccepted];
}

final class RegisterSubmittedEvent extends RegisterEvent {
  const RegisterSubmittedEvent();
}
