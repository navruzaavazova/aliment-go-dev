import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/usecases/load_case_hub_use_case.dart';
import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:cases/presentation/hub/bloc/case_hub_bloc.dart';
import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';

/// DI хаба дела S3. Скоуп — экрана. Дело, план и черновик анкеты —
/// `case_data` (D46), каталог — `reference`; загруженное держит use case —
/// свой у каждого блока.
class CaseHubDiModule extends BaseDiModule {
  const CaseHubDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Domain
      ..registerFactory(
        () => LoadCaseHubUseCase(
          caseRepository: getIt<CaseRepository>(),
          planRepository: getIt<PlanRepository>(),
          catalogRepository: getIt<CatalogRepository>(),
          draftService: getIt<LocalIntakeDraftService>(),
          resolver: DeadlineResolver(WorkingDayCalendar.ru()),
          clock: const SystemAppClock(),
        ),
      )
      ..registerFactory(
        () => SetCaseArchivedUseCase(repository: getIt<CaseRepository>()),
      )
      ..registerFactory(
        () => RenameCaseUseCase(repository: getIt<CaseRepository>()),
      )
      ///
      /// Presentation
      ..registerFactoryParam<CaseHubBloc, String, void>(
        (caseId, _) => CaseHubBloc(
          caseId: caseId,
          load: getIt<LoadCaseHubUseCase>(),
          setArchived: getIt<SetCaseArchivedUseCase>(),
          // Очередь — из корня: тост «Отменить» покажет S2 (AG-0031).
          removals: getIt<CaseRemovalQueue>(),
        ),
      )
      ..registerFactoryParam<RenameCaseBloc, CaseSummary, void>(
        (summary, _) => RenameCaseBloc(
          caseId: summary.id,
          rename: getIt<RenameCaseUseCase>(),
          title: summary.displayTitle,
          hasCustomTitle: summary.customTitle != null,
        ),
      );
  }
}
