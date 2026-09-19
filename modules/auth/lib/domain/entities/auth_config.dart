import 'package:equatable/equatable.dart';

/// Внешние адреса входа. Значения задаёт приложение (`lib/config/`),
/// модуль знает только форму.
class AuthConfig extends Equatable {
  const AuthConfig({required this.privacyPolicyUrl});

  /// Политика конфиденциальности — ссылка в подписи S0. Где она
  /// публикуется — ⏳ Q26.
  final String privacyPolicyUrl;

  @override
  List<Object?> get props => <Object?>[privacyPolicyUrl];
}
