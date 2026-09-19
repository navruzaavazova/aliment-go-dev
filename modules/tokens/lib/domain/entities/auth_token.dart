import 'package:equatable/equatable.dart';

/// Пара JWT-токенов. Пустые строки — токенов нет (гость / до логина).
///
/// Клиент содержимое JWT не разбирает: сроки жизни лежат в `exp` внутри
/// токенов и проверяются сервером, refresh — реактивный по 401.
class AuthToken extends Equatable {
  const AuthToken({required this.accessToken, required this.refreshToken});

  static const empty = AuthToken(accessToken: '', refreshToken: '');

  final String accessToken;
  final String refreshToken;

  bool get hasAccessToken => accessToken.isNotEmpty;

  bool get hasRefreshToken => refreshToken.isNotEmpty;

  /// Пара пригодна к работе: есть оба токена.
  ///
  /// Единственный критерий «сессия жива» на клиенте: и сплеш, и `AuthGuard`
  /// спрашивают его, а не собирают свою проверку — иначе две проверки
  /// разъедутся, и экран с гвардом начнут отвечать по-разному.
  bool get isComplete => hasAccessToken && hasRefreshToken;

  @override
  List<Object?> get props => [accessToken, refreshToken];

  /// Значения токенов наружу не отдаём: `Equatable` в debug печатает все поля,
  /// и первый же `'$token'` в логе, сообщении mocktail или `Bloc.observer`
  /// увёл бы JWT в консоль (CLAUDE.md, запреты 2 и 8). Видно только, есть ли токен.
  @override
  String toString() =>
      'AuthToken(access: ${_mask(accessToken)}, refresh: ${_mask(refreshToken)})';

  static String _mask(String token) => token.isEmpty ? '-' : '***';
}
