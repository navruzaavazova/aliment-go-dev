/// Вход по e-mail и паролю: дисклеймер S0, вход, регистрация с кодом
/// из письма, восстановление пароля (S1, D41).
///
/// Наружу торчат экраны, контракты их переходов, аргументы экранов, диалоги
/// результата (их показывает роутер), экран политики и сбросы локального
/// состояния — остальное внутренняя кухня модуля.
library;

export 'data/service/auth_local_reset.dart';
export 'data/service/registration_draft_local_reset.dart';
export 'di/auth_di_module.dart';
export 'domain/entities/auth_exit.dart';
export 'domain/entities/email.dart';
export 'presentation/account_created/account_created_screen.dart';
export 'presentation/disclaimer/disclaimer_screen.dart';
export 'presentation/login/login_screen.dart';
export 'presentation/password_reset/password_reset_screen.dart';
export 'presentation/privacy_policy/privacy_policy_screen.dart';
export 'presentation/register/register_screen.dart';
export 'presentation/shared/auth_dialogs.dart';
export 'presentation/start/start_screen.dart';
export 'presentation/verify_email/verify_email_args.dart';
export 'presentation/verify_email/verify_email_screen.dart';
export 'router/account_created_router.dart';
export 'router/disclaimer_router.dart';
export 'router/login_router.dart';
export 'router/password_reset_router.dart';
export 'router/privacy_policy_router.dart';
export 'router/register_router.dart';
export 'router/start_router.dart';
export 'router/verify_email_router.dart';
