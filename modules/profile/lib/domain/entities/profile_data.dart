import 'package:equatable/equatable.dart';
import 'package:profile/domain/entities/account.dart';

/// Кого показывает профиль: гостя или аккаунт (SPEC AG-0032 §2–3).
sealed class ProfileData extends Equatable {
  const ProfileData();
}

/// Сессии нет: S11-guest.
final class GuestProfile extends ProfileData {
  const GuestProfile();

  @override
  List<Object?> get props => [];
}

/// Вошедший. [account] — ответ `/me`; `null` — нет сети или ошибка:
/// карточка с почтой из сессии и без подписи, остальное работает.
final class AccountProfile extends ProfileData {
  const AccountProfile({this.email, this.account});

  /// Почта для карточки и диалогов: из `/me`, иначе из сессии. `null` —
  /// сессия жива, а почта не прочиталась: карточки нет до ответа `/me`.
  final String? email;

  final Account? account;

  @override
  List<Object?> get props => [email, account];
}
