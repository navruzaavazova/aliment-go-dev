/// Вход по e-mail и паролю: дисклеймер S0, вход, регистрация с кодом
/// из письма, восстановление пароля (S1, D41).
///
/// Наружу торчат экраны, контракты их переходов, аргументы экранов, диалоги
/// результата (их показывает роутер), конфиг адресов и сброс локального
/// состояния для дебаг-меню — остальное внутренняя кухня модуля.
library;

export 'data/service/auth_local_reset.dart';
export 'di/auth_di_module.dart';
export 'domain/entities/auth_config.dart';
export 'presentation/disclaimer/disclaimer_screen.dart';
export 'presentation/start/start_screen.dart';
export 'router/disclaimer_router.dart';
export 'router/start_router.dart';
