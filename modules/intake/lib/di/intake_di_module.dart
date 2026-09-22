import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/service/intake_sync_service_impl.dart';
import 'package:intake/data/service/system_clock.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/clear_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';
import 'package:intake/presentation/children/bloc/children_bloc.dart';
import 'package:intake/presentation/enforcement/bloc/enforcement_bloc.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/bloc/parties_bloc.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:intake/presentation/writ/bloc/writ_bloc.dart';

/// DI анкеты. Домен дела приезжает вместе с ней — анкета заполняет
/// состояние дела, а не свои поля (D46).
///
/// Скоуп открывает корень анкеты (`IntakeFlowScreen`), экраны шагов
/// делят его — скоупы считают ссылки. Одиночки скоупа:
/// - [IntakeSyncService] со своим стримом исходов: фоновая отправка
///   переживает переходы между шагами, и второй сервис рядом означал бы
///   вторую отправку;
/// - [IntakeSession] — последний сохранённый черновик и несохранённые формы
///   шагов, общие для всех экранов анкеты.
///
/// Остальное — фабрики.
class IntakeDiModule extends BaseDiModule {
  const IntakeDiModule() : super(dependencies: const [CaseDiModule()]);

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<IntakeDraftRepository>(
        () => IntakeDraftRepositoryImpl(
          secureStorage: getIt<SecureStorage>(),
          localStorage: getIt<LocalStorage>(),
          uuid: getIt<UuidGenerator>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory<Clock>(() => const SystemClock())
      ..registerLazySingleton<IntakeSyncService>(
        () => IntakeSyncServiceImpl(
          caseRepository: getIt<CaseRepository>(),
          draftRepository: getIt<IntakeDraftRepository>(),
          logger: getIt<Logger>(),
        ),
        dispose: (service) => service.dispose(),
      )
      ///
      /// Domain
      ..registerFactory(
        () => ReadIntakeDraftUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => SaveIntakeStepUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
          syncService: getIt<IntakeSyncService>(),
        ),
      )
      ..registerFactory(
        () => SyncIntakeDraftUseCase(syncService: getIt<IntakeSyncService>()),
      )
      ..registerFactory(
        () => ClearIntakeDraftUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
        ),
      )
      ///
      /// Presentation
      ..registerLazySingleton<IntakeSession>(IntakeSession.new)
      ..registerFactory(
        () => IntakeStepSaver(
          saveStep: getIt<SaveIntakeStepUseCase>(),
          session: getIt<IntakeSession>(),
        ),
      )
      ..registerFactory(
        () => IntakeFlowBloc(
          readDraft: getIt<ReadIntakeDraftUseCase>(),
          syncDraft: getIt<SyncIntakeDraftUseCase>(),
          syncService: getIt<IntakeSyncService>(),
          session: getIt<IntakeSession>(),
        ),
      )
      ..registerFactory(
        () => PartiesBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: getIt<Clock>(),
        ),
      )
      ..registerFactory(
        () => ChildrenBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: getIt<Clock>(),
        ),
      )
      ..registerFactory(
        () => WritBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: getIt<Clock>(),
        ),
      )
      ..registerFactory(
        () => EnforcementBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: getIt<Clock>(),
        ),
      )
      ..registerFactory(
        () => SubmissionsBloc(
          saver: getIt<IntakeStepSaver>(),
          syncDraft: getIt<SyncIntakeDraftUseCase>(),
        ),
      );
  }
}
