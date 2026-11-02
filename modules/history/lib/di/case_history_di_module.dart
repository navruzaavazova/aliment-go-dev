import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:history/domain/entities/case_history_target.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:reference/reference.dart';

/// DI S10. Скоуп — экрана.
///
/// Своих данных у модуля нет: журнал — `case_data` (D46), банк вопросов
/// и каталог — `reference`. Из корневого скоупа — `CaseHistoryRepository`,
/// `QuestionBankRepository`, `CatalogRepository`. Банк держит use case —
/// свой у каждого блока.
class CaseHistoryDiModule extends BaseDiModule {
  const CaseHistoryDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Domain
      ..registerFactory(
        () => LoadCaseHistoryUseCase(
          historyRepository: getIt<CaseHistoryRepository>(),
          questionBankRepository: getIt<QuestionBankRepository>(),
          catalogRepository: getIt<CatalogRepository>(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<CaseHistoryBloc, CaseHistoryTarget, void>(
        (target, _) => CaseHistoryBloc(
          target: target,
          load: getIt<LoadCaseHistoryUseCase>(),
        ),
      );
  }
}
