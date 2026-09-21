import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/service/intake_sync_service_impl.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/clear_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';

/// DI анкеты. Домен дела приезжает вместе с ней — анкета заполняет
/// состояние дела, а не свои поля (D46).
///
/// [IntakeSyncService] — lazySingleton со своим стримом исходов: фоновая
/// отправка переживает переходы между шагами, и второй сервис рядом означал бы
/// вторую отправку. Остальное — фабрики.
///
/// Блоки экранов регистрирует задача экранов анкеты.
class IntakeDiModule extends BaseDiModule {
  const IntakeDiModule() : super(dependencies: const [CaseDiModule()]);

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<IntakeDraftRepository>(
        () => IntakeDraftRepositoryImpl(
          secureStorage: getIt<SecureStorage>(),
          localStorage: getIt<LocalStorage>(),
          uuid: getIt<UuidGenerator>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerLazySingleton<IntakeSyncService>(
        () => IntakeSyncServiceImpl(
          caseRepository: getIt<CaseRepository>(),
          draftRepository: getIt<IntakeDraftRepository>(),
          logger: getIt<Logger>(),
        ),
        dispose: (service) => service.dispose(),
      )
      ///
      /// Domain
      ..registerFactory(
        () => ReadIntakeDraftUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => SaveIntakeStepUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
          syncService: getIt<IntakeSyncService>(),
        ),
      )
      ..registerFactory(
        () => SyncIntakeDraftUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
          syncService: getIt<IntakeSyncService>(),
        ),
      )
      ..registerFactory(
        () => ClearIntakeDraftUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
        ),
      );
  }
}
