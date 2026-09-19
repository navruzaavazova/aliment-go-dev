/// Модуль auth-токенов: хранение пары access/refresh в secure storage,
/// single-flight refresh по 401, `AuthInterceptor` для `Dio`.
///
/// Логин сюда не входит — будущая фича авторизации сохраняет пару
/// через `TokensService.saveAuthToken`.
library;

export 'data/interceptors/auth_interceptor.dart';
export 'di/tokens_di_module.dart';
export 'domain/entities/auth_token.dart';
export 'domain/services/session_lifecycle_service.dart';
export 'domain/services/tokens_service.dart';
