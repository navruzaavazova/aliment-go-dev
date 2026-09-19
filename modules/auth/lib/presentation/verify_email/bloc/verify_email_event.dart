part of 'verify_email_bloc.dart';

sealed class VerifyEmailEvent extends BaseEvent {
  const VerifyEmailEvent();
}

/// Экран показан — пошёл отсчёт повтора.
final class VerifyEmailStartedEvent extends VerifyEmailEvent {
  const VerifyEmailStartedEvent();
}

/// Код правят (ещё не полный или полный заново).
final class VerifyCodeChangedEvent extends VerifyEmailEvent {
  const VerifyCodeChangedEvent(this.code);

  final String code;

  @override
  List<Object?> get props => <Object?>[code];
}

/// Набрана шестая цифра — код уходит на проверку сам.
final class VerifyCodeCompletedEvent extends VerifyEmailEvent {
  const VerifyCodeCompletedEvent();
}

/// «Подтвердить».
final class VerifySubmittedEvent extends VerifyEmailEvent {
  const VerifySubmittedEvent();
}

/// «Отправить код повторно» — ссылкой или кнопкой после ошибки.
final class VerifyResendRequestedEvent extends VerifyEmailEvent {
  const VerifyResendRequestedEvent();
}

/// Тик отсчётов.
final class _VerifyTickedEvent extends VerifyEmailEvent {
  const _VerifyTickedEvent();
}
