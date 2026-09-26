import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';
import 'package:reference/reference.dart';

/// DI плана (S8). Скоуп — экрана: открывает `PlanScreen`.
///
/// Своих данных у модуля нет: ход и дело — `case_data` (D46), каталог —
/// `reference` (D54). Из корневого скоупа берутся `TurnRepository`,
/// `CaseRepository`, `CatalogRepository` и `Logger`.
class PlanDiModule extends BaseDiModule {
  const PlanDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Domain
      ..registerFactory(() => DeadlineResolver(WorkingDayCalendar.ru()))
      ..registerFactory(
        () => LoadPlanUseCase(
          turnRepository: getIt<TurnRepository>(),
          caseRepository: getIt<CaseRepository>(),
          catalogRepository: getIt<CatalogRepository>(),
          resolver: getIt<DeadlineResolver>(),
          clock: const SystemAppClock(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<PlanBloc, PlanTarget, void>(
        (target, _) => PlanBloc(
          target: target,
          loadPlan: getIt<LoadPlanUseCase>(),
          logger: getIt<Logger>(),
        ),
      );
  }
}
