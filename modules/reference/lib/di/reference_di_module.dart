import 'package:common_base/di.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';
import 'package:reference/data/data_source/catalog_local_data_source.dart';
import 'package:reference/data/data_source/catalog_remote_data_source.dart';
import 'package:reference/data/data_source/guide_local_data_source.dart';
import 'package:reference/data/data_source/guide_remote_data_source.dart';
import 'package:reference/data/data_source/question_bank_local_data_source.dart';
import 'package:reference/data/data_source/question_bank_remote_data_source.dart';
import 'package:reference/data/repository/catalog_repository_impl.dart';
import 'package:reference/data/repository/guide_repository_impl.dart';
import 'package:reference/data/repository/question_bank_repository_impl.dart';
import 'package:reference/domain/repository_interfaces/catalog_repository.dart';
import 'package:reference/domain/repository_interfaces/guide_repository.dart';
import 'package:reference/domain/repository_interfaces/question_bank_repository.dart';

/// DI справочников. Своего скоупа нет: модуль подключается в `dependencies`
/// корня приложения — справочники нужны S7 и S8, а фича от фичи не зависит
/// (D46, D54). Регистрации — фабрики без состояния: кэш живёт в `LocalStorage`.
///
/// Из корневого скоупа берутся `RestClientService`, `LocalStorage`, `Logger`,
/// а для справочных файлов (AG-0047) — `FileDownloader` и `NetworkConfig`.
class ReferenceDiModule extends BaseDiModule {
  const ReferenceDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<QuestionBankRemoteDataSource>(
        () => QuestionBankRemoteDataSourceImpl(
          restClient: getIt<RestClientService>(),
        ),
      )
      ..registerFactory<QuestionBankLocalDataSource>(
        () => QuestionBankLocalDataSourceImpl(
          localStorage: getIt<LocalStorage>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<QuestionBankRepository>(
        () => QuestionBankRepositoryImpl(
          remoteDataSource: getIt<QuestionBankRemoteDataSource>(),
          localDataSource: getIt<QuestionBankLocalDataSource>(),
          clock: const SystemAppClock(),
        ),
      )
      ..registerFactory<CatalogRemoteDataSource>(
        () =>
            CatalogRemoteDataSourceImpl(restClient: getIt<RestClientService>()),
      )
      ..registerFactory<CatalogLocalDataSource>(
        () => CatalogLocalDataSourceImpl(
          localStorage: getIt<LocalStorage>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<CatalogRepository>(
        () => CatalogRepositoryImpl(
          remoteDataSource: getIt<CatalogRemoteDataSource>(),
          localDataSource: getIt<CatalogLocalDataSource>(),
          clock: const SystemAppClock(),
        ),
      )
      // Справочные файлы клиента (PDF иска, D83): клиент файлов без токена,
      // адрес API — абсолютный.
      ..registerFactory<GuideRemoteDataSource>(
        () => GuideRemoteDataSourceImpl(
          downloader: getIt<FileDownloader>(),
          baseUrl: getIt<NetworkConfig>().baseUrl,
        ),
      )
      ..registerFactory<GuideLocalDataSource>(GuideLocalDataSourceImpl.new)
      ..registerFactory<GuideRepository>(
        () => GuideRepositoryImpl(
          remoteDataSource: getIt<GuideRemoteDataSource>(),
          localDataSource: getIt<GuideLocalDataSource>(),
        ),
      );
  }
}
