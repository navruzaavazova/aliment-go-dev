import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/data_source/documents_remote_data_source.dart';
import 'package:case_data/data/data_source/history_remote_data_source.dart';
import 'package:case_data/data/data_source/plan_remote_data_source.dart';
import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/repository/case_history_repository_impl.dart';
import 'package:case_data/data/repository/case_repository_impl.dart';
import 'package:case_data/data/repository/document_repository_impl.dart';
import 'package:case_data/data/repository/plan_repository_impl.dart';
import 'package:case_data/data/repository/turn_repository_impl.dart';
import 'package:case_data/data/service/case_list_cache_reset.dart';
import 'package:case_data/data/service/case_removal_queue_impl.dart';
import 'package:case_data/data/service/case_visit_service_impl.dart';
import 'package:case_data/data/storage/case_list_cache.dart';
import 'package:case_data/domain/repository_interfaces/case_history_repository.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';
import 'package:case_data/domain/repository_interfaces/document_repository.dart';
import 'package:case_data/domain/repository_interfaces/plan_repository.dart';
import 'package:case_data/domain/repository_interfaces/turn_repository.dart';
import 'package:case_data/domain/services/case_removal_queue.dart';
import 'package:case_data/domain/services/case_visit_service.dart';
import 'package:case_data/domain/services/local_intake_draft_service.dart';
import 'package:case_data/domain/services/prepared_documents_reporter.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// DI домена дела. Своего скоупа нет: модуль подключается в `dependencies`
/// корня приложения — дело из анкеты создаётся и после входа, вне скоупа
/// любой фичи (D51). Регистрации — фабрики без состояния.
///
/// Из корневого скоупа берётся `RestClientService` с `AuthInterceptor`:
/// эндпоинты `cases`, `turns`, `plan`, `documents` и `history` требуют токен.
/// Отметки «последнее открытое» — в `LocalStorage` корня (D68).
class CaseDiModule extends BaseDiModule {
  const CaseDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<CasesRemoteDataSource>(
        () => CasesRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<TurnsRemoteDataSource>(
        () => TurnsRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      // Удаление с отменой (AG-0031): одна очередь на процесс — удаление
      // переживает уход с S2. Что стирать вместе с делом — список корня.
      ..registerLazySingleton<CaseRemovalQueueImpl>(
        () => CaseRemovalQueueImpl(
          repository: getIt.call<CaseRepository>,
          drafts: getIt<LocalIntakeDraftService>(),
          localData: getIt<List<CaseLocalData>>(),
          logger: getIt<Logger>(),
        ),
        dispose: (queue) => queue.dispose(),
      )
      ..registerLazySingleton<CaseRemovalQueue>(
        getIt.call<CaseRemovalQueueImpl>,
      )
      // Кэш списка дел (Д-104): стирают и 401 сразу, и полный сброс данных.
      ..registerLazySingleton<CaseListCacheReset>(
        () => CaseListCacheReset(
          secureStorage: getIt<SecureStorage>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<CaseRepository>(
        () => CaseRepositoryImpl(
          remoteDataSource: getIt<CasesRemoteDataSource>(),
          cache: CaseListCache(
            storage: getIt<SecureStorage>(),
            logger: getIt<Logger>(),
          ),
        ),
      )
      ..registerFactory<TurnRepository>(
        () => TurnRepositoryImpl(
          remoteDataSource: getIt<TurnsRemoteDataSource>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<DocumentsRemoteDataSource>(
        () => DocumentsRemoteDataSourceImpl(
          restClient: getIt<RestClientService>(),
        ),
      )
      ..registerFactory<DocumentRepository>(
        () => DocumentRepositoryImpl(
          remoteDataSource: getIt<DocumentsRemoteDataSource>(),
          fileDownloader: getIt<FileDownloader>(),
        ),
      )
      ..registerFactory<PlanRemoteDataSource>(
        () => PlanRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<PlanRepository>(
        () =>
            PlanRepositoryImpl(remoteDataSource: getIt<PlanRemoteDataSource>()),
      )
      // Журнал дела S10 (D72).
      ..registerFactory<HistoryRemoteDataSource>(
        () =>
            HistoryRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<CaseHistoryRepository>(
        () => CaseHistoryRepositoryImpl(
          remoteDataSource: getIt<HistoryRemoteDataSource>(),
          logger: getIt<Logger>(),
        ),
      )
      // Событие S10 «Подготовлен документ» (AG-0046): S8 и S9 сообщают
      // о скачивании и «Поделиться», не дожидаясь ответа.
      ..registerFactory<PreparedDocumentsReporter>(
        () => PreparedDocumentsReporter(
          repository: getIt<CaseHistoryRepository>(),
          clock: const SystemAppClock(),
          logger: getIt<Logger>(),
        ),
      )
      ///
      /// Device
      // Одиночка: очередь записей отметок — у экземпляра.
      ..registerLazySingleton<CaseVisitService>(
        () => CaseVisitServiceImpl(
          localStorage: getIt<LocalStorage>(),
          clock: const SystemAppClock(),
          logger: getIt<Logger>(),
        ),
      );
  }
}
