import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/service/intake_sync_service_impl.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:tokens/tokens.dart';

/// Часть анкеты, которая живёт весь процесс: отправка черновика (D51).
///
/// Подключается в `dependencies` корня. Отправка одна на приложение:
/// анкета, перенос после входа и S5 ([PendingCaseService]) делят один
/// экземпляр — и одну отправку за раз, иначе параллельные `POST` из разных
/// скоупов создали бы гонку за ключ идемпотентности (D45).
///
/// Из корневого скоупа берутся `CaseRepository` (`CaseDiModule` — тоже
/// в корне), хранилища, `UuidGenerator`, `TokensService` и `Logger`.
class IntakeSharedDiModule extends BaseDiModule {
  const IntakeSharedDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ..registerLazySingleton<IntakeSyncServiceImpl>(
        () => IntakeSyncServiceImpl(
          caseRepository: getIt<CaseRepository>(),
          draftRepository: IntakeDraftRepositoryImpl(
            secureStorage: getIt<SecureStorage>(),
            localStorage: getIt<LocalStorage>(),
            uuid: getIt<UuidGenerator>(),
            logger: getIt<Logger>(),
          ),
          tokensService: getIt<TokensService>(),
          logger: getIt<Logger>(),
        ),
        dispose: (service) => service.dispose(),
      )
      // Один экземпляр под двумя интерфейсами: анкете — отправка,
      // ситуации — дело из анкеты.
      ..registerLazySingleton<IntakeSyncService>(
        getIt.call<IntakeSyncServiceImpl>,
      )
      ..registerLazySingleton<PendingCaseService>(
        getIt.call<IntakeSyncServiceImpl>,
      );
  }
}
