import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:tokens/data/data_source/tokens_remote_data_source.dart';
import 'package:tokens/data/interceptors/auth_interceptor.dart';
import 'package:tokens/data/service/session_account_service_impl.dart';
import 'package:tokens/data/service/tokens_service_impl.dart';
import 'package:tokens/data/storage/token_pair_storage.dart';
import 'package:tokens/domain/services/session_account_service.dart';
import 'package:tokens/domain/services/session_lifecycle_service.dart';
import 'package:tokens/domain/services/tokens_service.dart';

/// DI модуля tokens. Своего скоупа нет: приезжает в базовый скоуп через
/// `dependencies` core-модуля приложения — токены нужны всем фичам.
///
/// Всё lazySingleton: [TokenPairStorage] держит кэш пары,
/// [TokensServiceImpl] — single-flight, остальное — stateless-инфраструктура.
///
/// [SessionLifecycleService] регистрирует не этот модуль, а навигация:
/// уводить на вход умеет только тот, кто знает граф роутов.
class TokensDiModule extends BaseDiModule {
  const TokensDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerLazySingleton<TokenPairStorage>(
        () => TokenPairStorage(getIt<SecureStorage>()),
      )
      ..registerLazySingleton<TokensRemoteDataSource>(
        // Свой RestClientService поверх «голого» Dio (без AuthInterceptor):
        // 401 на самом refresh не должен снова запускать refresh. Версия
        // контракта — как у всех запросов к API (D70); интерцептор
        // регистрирует корень приложения.
        () => TokensRemoteDataSourceImpl(
          restClient: RestClientService(
            createDio(
              getIt<NetworkConfig>(),
              interceptors: [getIt<ContractVersionInterceptor>()],
            ),
            errorHandler: getIt<NetworkErrorHandler>(),
          ),
        ),
      )
      ..registerLazySingleton<TokensService>(
        () => TokensServiceImpl(
          storage: getIt<TokenPairStorage>(),
          remoteDataSource: getIt<TokensRemoteDataSource>(),
          sessionLifecycle: getIt<SessionLifecycleService>(),
          logger: getIt<Logger>(),
        ),
      )
      // Чья сессия и сверка входа после 401 (D70). Что стирать — список
      // корня приложения: модуль токенов фич не знает.
      ..registerLazySingleton<SessionAccountService>(
        () => SessionAccountServiceImpl(
          storage: getIt<SecureStorage>(),
          localData: getIt<List<LocalDataReset>>(),
          clock: const SystemAppClock(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerLazySingleton<AuthInterceptor>(
        // Dio — лениво: сам Dio создаётся с этим интерцептором,
        // резолвить его при регистрации нельзя (цикл).
        () => AuthInterceptor(
          tokensService: getIt<TokensService>(),
          dio: () => getIt<Dio>(),
          logger: getIt<Logger>(),
        ),
      );
  }
}
