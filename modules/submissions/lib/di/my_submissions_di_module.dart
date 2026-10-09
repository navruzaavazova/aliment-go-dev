import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:reference/reference.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/domain/usecases/load_my_submissions_use_case.dart';
import 'package:submissions/presentation/bloc/my_submissions_bloc.dart';

/// DI «Мои подачи». Скоуп — экрана.
///
/// Своих данных у модуля нет: дело и ход — `case_data` (D46), каталог —
/// `reference`. Из корневого скоупа — `CaseRepository`, `TurnRepository`,
/// `CatalogRepository`. Загруженные дело и ход держит use case — свой
/// у каждого блока.
class MySubmissionsDiModule extends BaseDiModule {
  const MySubmissionsDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Domain
      ..registerFactory(
        () => LoadMySubmissionsUseCase(
          caseRepository: getIt<CaseRepository>(),
          turnRepository: getIt<TurnRepository>(),
          catalogRepository: getIt<CatalogRepository>(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<MySubmissionsBloc, SubmissionsTarget, void>(
        (target, _) => MySubmissionsBloc(
          target: target,
          load: getIt<LoadMySubmissionsUseCase>(),
        ),
      );
  }
}
