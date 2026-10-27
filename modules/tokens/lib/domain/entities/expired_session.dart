import 'package:equatable/equatable.dart';

/// Сессия кончилась по 401, а вход ещё не случился (D70).
///
/// [email] — ПДн: не логировать.
class ExpiredSession extends Equatable {
  const ExpiredSession({required this.expiredAt, this.email});

  /// Почта аккаунта, чья сессия истекла; `null` — неизвестна (сессия
  /// открыта до AG-0031, почту тогда не запоминали).
  final String? email;

  final DateTime expiredAt;

  @override
  List<Object?> get props => <Object?>[email, expiredAt];
}
