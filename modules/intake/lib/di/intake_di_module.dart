import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/repository/in_memory_intake_draft_repository.dart';
import 'package:intake/data/repository/intake_case_edit_repository_impl.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/data/service/intake_links_impl.dart';
import 'package:intake/data/service/noop_intake_sync_service.dart';
import 'package:intake/data/service/system_clock.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/domain/repository_interfaces/intake_case_edit_repository.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/clear_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/load_case_edit_draft_use_case.dart';
import 'package:intake/domain/usecases/load_catalog_use_case.dart';
import 'package:intake/domain/usecases/load_document_catalog_use_case.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/domain/usecases/save_submissions_use_case.dart';
import 'package:intake/domain/usecases/submit_case_edit_use_case.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';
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
import 'package:reference/reference.dart';

/// DI анкеты.
///
/// Скоуп открывает анкета (`IntakeFlowScreen`), тела шагов внутри неё
/// делят его — скоупы считают ссылки. [IntakeSyncService] — из корня
/// (`IntakeSharedDiModule`, D51): отправка переживает и анкету, и вход;
/// [CatalogRepository] — тоже из корня (`ReferenceDiModule`). Выбор
/// документа — роут поверх анкеты: открывает тот же скоуп, пока анкета под
/// ним жива. У формы подачи свой модуль (`SubmissionFormDiModule`): её
/// открывает и S9 (AG-0022).
/// Одиночка скоупа:
/// - [IntakeSession] — последний сохранённый черновик и несохранённые формы
///   шагов, общие для всех шагов анкеты.
///
/// Остальное — фабрики.
///
/// Анкета готового дела ([IntakeCaseEdit], D84) — свой скоуп ([scopeName]):
/// черновик — [InMemoryIntakeDraftRepository] одиночкой скоупа, отправка —
/// [NoopIntakeSyncService], он перекрывает корневой `IntakeSyncServiceImpl`:
/// правка не уходит черновиком нового дела. Выбор региона поверх правки
/// открывает свой скоуп анкеты нового дела — его блоку зависимости
/// не нужны.
class IntakeDiModule extends BaseDiModule {
  const IntakeDiModule({this.target = IntakeTarget.newCase});

  final IntakeTarget target;

  /// Новое дело — имя по типу, как раньше: выбор документа и региона
  /// поверх анкеты открывают тот же скоуп. Правка готового дела — свой.
  @override
  String get scopeName {
    final base = super.scopeName;

    return switch (target) {
      IntakeNewCase() => base,
      IntakeCaseEdit(:final scopeKey) => '$base.$scopeKey',
    };
  }

  @override
  void initModule(GetIt getIt) {
    switch (target) {
      case IntakeNewCase():
        getIt.registerFactory<IntakeDraftRepository>(
          () => IntakeDraftRepositoryImpl(
            secureStorage: getIt<SecureStorage>(),
            localStorage: getIt<LocalStorage>(),
            uuid: getIt<UuidGenerator>(),
            logger: getIt<Logger>(),
          ),
        );
      case IntakeCaseEdit():
        getIt
          ..registerLazySingleton<IntakeDraftRepository>(
            InMemoryIntakeDraftRepository.new,
          )
          ..registerLazySingleton<IntakeSyncService>(
            () => const NoopIntakeSyncService(),
          );
    }

    getIt
      ///
      /// Data
      ..registerFactory<IntakeCaseEditRepository>(
        () => IntakeCaseEditRepositoryImpl(
          caseRepository: getIt<CaseRepository>(),
        ),
      )
      ..registerFactory<Clock>(() => const SystemClock())
      ..registerFactory<IntakeLinks>(
        () => IntakeLinksImpl(launcher: getIt<AppUrlLauncher>()),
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
        () => SaveIntakeStatusUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
          syncService: getIt<IntakeSyncService>(),
        ),
      )
      ..registerFactory(
        () => SaveSubmissionsUseCase(
          draftRepository: getIt<IntakeDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => LoadCatalogUseCase(catalogRepository: getIt<CatalogRepository>()),
      )
      ..registerFactory(
        () => LoadDocumentCatalogUseCase(
          catalogRepository: getIt<CatalogRepository>(),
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
      ..registerFactory(
        () => LoadCaseEditDraftUseCase(
          editRepository: getIt<IntakeCaseEditRepository>(),
          draftRepository: getIt<IntakeDraftRepository>(),
        ),
      )
      ..registerFactory(
        () => SubmitCaseEditUseCase(
          editRepository: getIt<IntakeCaseEditRepository>(),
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
          loadCaseDraft: getIt<LoadCaseEditDraftUseCase>(),
          submitCaseEdit: getIt<SubmitCaseEditUseCase>(),
          target: target,
        ),
      )
      ..registerFactory(
        () => StatusBloc(
          session: getIt<IntakeSession>(),
          saveStatus: getIt<SaveIntakeStatusUseCase>(),
          clock: getIt<Clock>(),
          statuses: target.statuses,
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
        () => DebtorBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          clock: getIt<Clock>(),
        ),
      )
      ..registerFactory(
        () => SubmissionsBloc(
          session: getIt<IntakeSession>(),
          saver: getIt<IntakeStepSaver>(),
          saveSubmissions: getIt<SaveSubmissionsUseCase>(),
          loadCatalog: getIt<LoadCatalogUseCase>(),
        ),
      )
      ..registerFactory(
        () => DocumentPickerBloc(
          loadCatalog: getIt<LoadDocumentCatalogUseCase>(),
        ),
      )
      ..registerFactory(RegionPickerBloc.new);
  }
}
