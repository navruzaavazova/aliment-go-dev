/// Модуль auth-токенов: хранение пары access/refresh в secure storage,
/// single-flight refresh по 401, `AuthInterceptor` для `Dio`.
///
/// Логин сюда не входит — будущая фича авторизации сохраняет пару
/// через `TokensService.saveAuthToken`.
library;

export 'data/interceptors/auth_interceptor.dart';
export 'data/service/session_account_service_impl.dart';
export 'di/tokens_di_module.dart';
export 'domain/entities/auth_token.dart';
export 'domain/entities/expired_session.dart';
export 'domain/entities/previous_session.dart';
export 'domain/services/session_account_service.dart';
export 'domain/services/session_lifecycle_service.dart';
export 'domain/services/tokens_service.dart';
