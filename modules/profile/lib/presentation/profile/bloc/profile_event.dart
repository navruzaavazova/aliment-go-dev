part of 'profile_bloc.dart';

sealed class ProfileEvent extends BaseEvent {
  const ProfileEvent();
}

/// Загрузка — одной очередью: открыли экран или вернулись на него.
sealed class ProfileLoadEvent extends ProfileEvent {
  const ProfileLoadEvent();
}

final class ProfileRequested extends ProfileLoadEvent {
  const ProfileRequested();
}

/// Экран снова наверху: гость мог войти.
final class ProfileRefreshed extends ProfileLoadEvent {
  const ProfileRefreshed();
}

final class ProfileLogoutTapped extends ProfileEvent {
  const ProfileLogoutTapped();
}

/// «Выйти» или «Выйти и удалить анкету» в диалоге.
final class ProfileLogoutConfirmed extends ProfileEvent {
  const ProfileLogoutConfirmed();
}

final class ProfileDeleteTapped extends ProfileEvent {
  const ProfileDeleteTapped();
}

/// Переходы без данных — один обработчик.
sealed class ProfileNavigationEvent extends ProfileEvent {
  const ProfileNavigationEvent();
}

final class ProfileBackTapped extends ProfileNavigationEvent {
  const ProfileBackTapped();
}

final class ProfilePolicyTapped extends ProfileNavigationEvent {
  const ProfilePolicyTapped();
}

final class ProfileLoginTapped extends ProfileNavigationEvent {
  const ProfileLoginTapped();
}

final class ProfileRegisterTapped extends ProfileNavigationEvent {
  const ProfileRegisterTapped();
}

/// «Продолжить» в диалоге шага 1.
final class ProfileDeleteContinued extends ProfileNavigationEvent {
  const ProfileDeleteContinued();
}
