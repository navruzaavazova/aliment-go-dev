import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/repository/case_repository_impl.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';
import 'package:common_base/di.dart';
import 'package:network/network.dart';

/// DI домена дела. Своего скоупа нет: модуль подключается через `dependencies`
/// того, кто работает с делом (анкета, список дел, план), и живёт в его скоупе.
///
/// Из корневого скоупа берётся `RestClientService` с `AuthInterceptor`:
/// эндпоинты `cases` требуют токен.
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
      ..registerFactory<CaseRepository>(
        () => CaseRepositoryImpl(
          remoteDataSource: getIt<CasesRemoteDataSource>(),
        ),
      );
  }
}
