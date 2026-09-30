import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/data_source/documents_remote_data_source.dart';
import 'package:case_data/data/data_source/turns_remote_data_source.dart';
import 'package:case_data/data/repository/case_repository_impl.dart';
import 'package:case_data/data/repository/document_repository_impl.dart';
import 'package:case_data/data/repository/turn_repository_impl.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';
import 'package:case_data/domain/repository_interfaces/document_repository.dart';
import 'package:case_data/domain/repository_interfaces/turn_repository.dart';
import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// DI домена дела. Своего скоупа нет: модуль подключается в `dependencies`
/// корня приложения — дело из анкеты создаётся и после входа, вне скоупа
/// любой фичи (D51). Регистрации — фабрики без состояния.
///
/// Из корневого скоупа берётся `RestClientService` с `AuthInterceptor`:
/// эндпоинты `cases`, `turns` и `documents` требуют токен.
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
      ..registerFactory<CaseRepository>(
        () => CaseRepositoryImpl(
          remoteDataSource: getIt<CasesRemoteDataSource>(),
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
      );
  }
}
