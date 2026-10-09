import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/di.dart';
import 'package:intake/di/submission_form_di_module.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';

import 'intake_mocks.dart';

/// DI формы подачи для тестов: часы и запись подачи — из [IntakeMocks],
/// календарь настоящий.
class SubmissionFormTestDiModule extends SubmissionFormDiModule {
  const SubmissionFormTestDiModule(this.mocks);

  final IntakeMocks mocks;

  @override
  void initModule(GetIt getIt) {
    getIt.registerFactoryParam<SubmissionFormBloc, SubmissionFormArgs, void>(
      (args, _) => SubmissionFormBloc(
        args: args,
        clock: mocks.clock,
        resolver: DeadlineResolver(WorkingDayCalendar.ru()),
        addSubmission: mocks.addSubmission,
        updateSubmission: mocks.updateSubmission,
        deleteSubmission: mocks.deleteSubmission,
      ),
    );
  }
}
