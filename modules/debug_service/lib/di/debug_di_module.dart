import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/data/logging/talker_app_logger.dart';
import 'package:debug_service/data/mock_data_policy_impl.dart';
import 'package:debug_service/data/network/alice_http_inspector.dart';
import 'package:debug_service/data/network/demo_cases_interceptor.dart';
import 'package:debug_service/data/network/noop_http_inspector.dart';
import 'package:debug_service/data/server_environment_resolver_impl.dart';
import 'package:debug_service/data/storage/debug_config_storage_impl.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:debug_service/domain/services/http_inspector.dart';
import 'package:debug_service/domain/services/server_environment_resolver.dart';
import 'package:flutter/widgets.dart';
import 'package:talker/talker.dart';

/// DI модуля debug_service. Своего скоупа нет: приезжает в базовый скоуп через
/// `dependencies` core-модуля — `Logger` и адрес сервера нужны всему приложению.
///
/// [talker] создаётся в bootstrap до DI и переживает рестарт: на него ссылаются
/// глобальные `Bloc.observer` и обработчики ошибок. [isDebugAvailable] тоже
/// приходит снаружи — гейт считается один раз на запуск.
class DebugDiModule extends BaseDiModule {
  const DebugDiModule({
    required this.talker,
    required this.presets,
    required this.isDebugAvailable,
  });

  final Talker talker;
  final ServerPresets presets;
  final bool isDebugAvailable;

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerLazySingleton<Talker>(() => talker)
      ..registerLazySingleton<Logger>(() => TalkerAppLogger(getIt<Talker>()))
      ..registerLazySingleton<DebugConfigStorage>(
        () => DebugConfigStorageImpl(getIt<LocalStorage>()),
      )
      ..registerLazySingleton<HttpInspector>(
        // Без дебага инспектора нет вовсе: ни интерцептора в Dio,
        // ни собранных тел запросов в памяти.
        () => isDebugAvailable
            ? AliceHttpInspector(getIt<GlobalKey<NavigatorState>>())
            : const NoopHttpInspector(),
      )
      // Демо-дела спецблоков на Mockoon (AG-0059): заголовок — только в dev
      // с дебагом, как и моки; настоящий бэкенд о нём не знает.
      ..registerLazySingleton<DemoCasesInterceptor>(
        () => DemoCasesInterceptor(
          storage: getIt<DebugConfigStorage>(),
          isEnabled: isDebugAvailable && FlavorConfig.current == Flavor.dev,
        ),
      )
      ///
      /// Domain
      ..registerLazySingleton<ServerPresets>(() => presets)
      ..registerLazySingleton<ServerEnvironmentResolver>(
        () => ServerEnvironmentResolverImpl(
          storage: getIt<DebugConfigStorage>(),
          presets: getIt<ServerPresets>(),
          flavor: FlavorConfig.current,
          isDebugAvailable: isDebugAvailable,
        ),
      )
      // Фичи спрашивают, брать ли моки, у интерфейса из common_base —
      // про дебаг-меню они не знают.
      ..registerLazySingleton<MockDataPolicy>(
        () => MockDataPolicyImpl(
          storage: getIt<DebugConfigStorage>(),
          flavor: FlavorConfig.current,
          isDebugAvailable: isDebugAvailable,
        ),
      );
  }
}
