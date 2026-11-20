import 'package:common_base/di.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/children/bloc/children_bloc.dart';
import 'package:intake/presentation/debtor/bloc/debtor_bloc.dart';
import 'package:intake/presentation/document_picker/bloc/document_picker_bloc.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/bloc/parties_bloc.dart';
import 'package:intake/presentation/region_picker/bloc/region_picker_bloc.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/status/bloc/status_bloc.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:intake/presentation/writ/bloc/writ_bloc.dart';

import 'intake_mocks.dart';

/// DI-модуль анкеты для тестов: юзкейсы, сервис отправки, ссылки и часы — из
/// [IntakeMocks], сессия и блоки настоящие. Экраны получают его через
/// параметр `module`.
class IntakeTestDiModule extends IntakeDiModule {
  const IntakeTestDiModule(this.mocks, {super.target});

  final IntakeMocks mocks;

  @override
  void initModule(GetIt getIt) {
    getIt
      ..registerFactory<Clock>(() => mocks.clock)
      ..registerFactory<IntakeLinks>(() => mocks.links)
      ..registerLazySingleton<IntakeSession>(IntakeSession.new)
      ..registerFactory(
        () => IntakeStepSaver(
          saveStep: mocks.saveStep,
          session: getIt<IntakeSession>(),
        ),
      )
      ..registerFactory(
        () => IntakeFlowBloc(
          readDraft: mocks.readDraft,
          syncDraft: mocks.syncDraft,
          syncService: mocks.syncService,
          session: getIt<IntakeSession>(),
          loadCaseDraft: mocks.loadCaseDraft,
          submitCaseEdit: mocks.submitCaseEdit,
          target: target,
        ),
      )
      ..registerFactory(
        () => PartiesBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: mocks.clock,
        ),
      )
      ..registerFactory(
        () => ChildrenBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: mocks.clock,
        ),
      )
      ..registerFactory(
        () => WritBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: mocks.clock,
        ),
      )
      ..registerFactory(
        () => StatusBloc(
          session: getIt<IntakeSession>(),
          saveStatus: mocks.saveStatus,
          clock: mocks.clock,
          statuses: target.statuses,
        ),
      )
      ..registerFactory(
        () => EnforcementBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: mocks.clock,
        ),
      )
      ..registerFactory(
        () => DebtorBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: mocks.clock,
        ),
      )
      ..registerFactory(
        () => SubmissionsBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          saveSubmissions: mocks.saveSubmissions,
          loadCatalog: mocks.loadCatalog,
        ),
      )
      ..registerFactory(
        () => DocumentPickerBloc(loadCatalog: mocks.loadDocumentCatalog),
      )
      ..registerFactory(RegionPickerBloc.new);
  }
}
