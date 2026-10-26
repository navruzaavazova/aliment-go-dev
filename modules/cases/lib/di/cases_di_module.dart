import 'package:case_data/case_data.dart';
import 'package:cases/domain/usecases/load_cases_use_case.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
import 'package:cases/domain/usecases/start_new_case_use_case.dart';
import 'package:cases/presentation/cases/bloc/cases_bloc.dart';
import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/tokens.dart';

/// DI списка дел S2. Скоуп — экрана.
///
/// Своих данных у модуля нет (D46): дела, план, отметки и черновик анкеты —
/// `case_data` (черновик реализует `intake`), сессия — `tokens`. Всё —
/// из корневого скоупа.
class CasesDiModule extends BaseDiModule {
  const CasesDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Domain
      ..registerFactory(
        () => LoadCasesUseCase(
          caseRepository: getIt<CaseRepository>(),
          draftService: getIt<LocalIntakeDraftService>(),
          visitService: getIt<CaseVisitService>(),
          tokensService: getIt<TokensService>(),
          clock: const SystemAppClock(),
        ),
      )
      ..registerFactory(
        () =>
            StartNewCaseUseCase(draftService: getIt<LocalIntakeDraftService>()),
      )
      ..registerFactory(
        () => ResolveComplaintUseCase(planRepository: getIt<PlanRepository>()),
      )
      ///
      /// Presentation
      ..registerFactory(
        () => CasesBloc(
          load: getIt<LoadCasesUseCase>(),
          startNew: getIt<StartNewCaseUseCase>(),
          resolveComplaint: getIt<ResolveComplaintUseCase>(),
        ),
      );
  }
}
