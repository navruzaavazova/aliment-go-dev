import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:intake/data/service/system_clock.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/domain/usecases/delete_submission_use_case.dart';
import 'package:intake/domain/usecases/update_submission_use_case.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';

/// DI формы подачи S4.5b — своя, а не анкеты: из S9 и «Мои подачи» форма
/// открывается без анкеты, её черновика и `IntakeSession` (AG-0022, AG-0023). Из анкеты форма
/// лежит поверх её скоупа, но черновика не знает и из него ничего не берёт.
///
/// [CaseRepository] — из корня (`CaseDiModule`). Всё — фабрики.
class SubmissionFormDiModule extends BaseDiModule {
  const SubmissionFormDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<Clock>(() => const SystemClock())
      ///
      /// Domain
      ..registerFactory(() => DeadlineResolver(WorkingDayCalendar.ru()))
      ..registerFactory(
        () => AddSubmissionUseCase(caseRepository: getIt<CaseRepository>()),
      )
      ..registerFactory(
        () => UpdateSubmissionUseCase(caseRepository: getIt<CaseRepository>()),
      )
      ..registerFactory(
        () => DeleteSubmissionUseCase(caseRepository: getIt<CaseRepository>()),
      )
      ///
      /// Presentation
      ..registerFactoryParam<SubmissionFormBloc, SubmissionFormArgs, void>(
        (args, _) => SubmissionFormBloc(
          args: args,
          clock: getIt<Clock>(),
          resolver: getIt<DeadlineResolver>(),
          addSubmission: getIt<AddSubmissionUseCase>(),
          updateSubmission: getIt<UpdateSubmissionUseCase>(),
          deleteSubmission: getIt<DeleteSubmissionUseCase>(),
        ),
      );
  }
}
