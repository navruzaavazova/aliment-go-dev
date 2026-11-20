import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:plan/data/service/plan_lawyer_contacts_impl.dart';
import 'package:plan/data/service/plan_links_impl.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';
import 'package:plan/domain/services/plan_links.dart';
import 'package:plan/domain/usecases/check_guide_use_case.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';
import 'package:plan/domain/usecases/download_guide_use_case.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/domain/usecases/open_guide_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';
import 'package:reference/reference.dart';

/// DI плана (S8). Скоуп — экрана: открывает `PlanScreen`.
///
/// Своих данных у модуля нет, кроме адресов сайтов шагов (`PlanLinks`,
/// D74) и контактов юриста клиента (`PlanLawyerContacts`, К-7): ход и дело — `case_data` (D46), каталог —
/// `reference` (D54), документы — `case_data` (D56). Из корневого скоупа
/// берутся `TurnRepository`, `PlanRepository` (S8 в архиве, D72),
/// `CaseRepository`, `DocumentRepository`, `PreparedDocumentsReporter`
/// (событие S10 о скачивании, AG-0046),
/// `CatalogRepository`, `FileSaveService`, `ZipService`, `AppUrlLauncher`,
/// `GuideRepository` и `FileOpenService` (PDF иска, AG-0047) и `Logger`.
class PlanDiModule extends BaseDiModule {
  const PlanDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<PlanLinks>(
        () => PlanLinksImpl(launcher: getIt<AppUrlLauncher>()),
      )
      ..registerFactory<PlanLawyerContacts>(
        () => PlanLawyerContactsImpl(launcher: getIt<AppUrlLauncher>()),
      )
      ///
      /// Domain
      ..registerFactory(() => DeadlineResolver(WorkingDayCalendar.ru()))
      ..registerFactory(
        () => LoadPlanUseCase(
          turnRepository: getIt<TurnRepository>(),
          planRepository: getIt<PlanRepository>(),
          caseRepository: getIt<CaseRepository>(),
          catalogRepository: getIt<CatalogRepository>(),
          bankRepository: getIt<QuestionBankRepository>(),
          resolver: getIt<DeadlineResolver>(),
          clock: const SystemAppClock(),
        ),
      )
      ..registerFactory(
        () => DownloadPlanDocumentsUseCase(
          documentRepository: getIt<DocumentRepository>(),
          zipService: getIt<ZipService>(),
          fileSaveService: getIt<FileSaveService>(),
          reporter: getIt<PreparedDocumentsReporter>(),
          logger: getIt<Logger>(),
        ),
      )
      ..registerFactory(
        () => DownloadDocumentUseCase(
          documentRepository: getIt<DocumentRepository>(),
          fileSaveService: getIt<FileSaveService>(),
          reporter: getIt<PreparedDocumentsReporter>(),
        ),
      )
      // PDF-инструкция шага (D83): справочный файл клиента, не документ дела.
      ..registerFactory(
        () => CheckGuideUseCase(repository: getIt<GuideRepository>()),
      )
      ..registerFactory(
        () => DownloadGuideUseCase(repository: getIt<GuideRepository>()),
      )
      ..registerFactory(
        () => OpenGuideUseCase(fileOpenService: getIt<FileOpenService>()),
      )
      ///
      /// Presentation
      ..registerFactoryParam<PlanBloc, PlanTarget, void>(
        (target, _) => PlanBloc(
          target: target,
          loadPlan: getIt<LoadPlanUseCase>(),
          downloadPlanDocuments: getIt<DownloadPlanDocumentsUseCase>(),
          downloadDocument: getIt<DownloadDocumentUseCase>(),
          checkGuide: getIt<CheckGuideUseCase>(),
          downloadGuide: getIt<DownloadGuideUseCase>(),
          openGuide: getIt<OpenGuideUseCase>(),
          logger: getIt<Logger>(),
        ),
      );
  }
}
