import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/data/service/document_links_impl.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/services/document_links.dart';
import 'package:documents/domain/usecases/fetch_document_file_use_case.dart';
import 'package:documents/domain/usecases/load_document_use_case.dart';
import 'package:documents/domain/usecases/render_document_use_case.dart';
import 'package:documents/domain/usecases/save_document_use_case.dart';
import 'package:documents/domain/usecases/save_fields_use_case.dart';
import 'package:documents/domain/usecases/share_document_use_case.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:reference/reference.dart';

/// DI документа (S9). Скоуп — экрана: открывает `DocumentScreen`.
///
/// Своих данных у модуля нет: дело и документы — `case_data` (D46),
/// каталог — `reference`. Из корневого скоупа берутся `CaseRepository`,
/// `DocumentRepository`, `PreparedDocumentsReporter` (событие S10
/// о скачивании и «Поделиться», AG-0046), `CatalogRepository`, `FileSaveService`,
/// `ShareFileService`, `AppUrlLauncher` и `Logger`.
class DocumentDiModule extends BaseDiModule {
  const DocumentDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Data
      ..registerFactory<DocumentLinks>(
        () => DocumentLinksImpl(launcher: getIt<AppUrlLauncher>()),
      )
      ///
      /// Domain
      ..registerFactory(
        () => LoadDocumentUseCase(
          catalogRepository: getIt<CatalogRepository>(),
          caseRepository: getIt<CaseRepository>(),
          documentRepository: getIt<DocumentRepository>(),
        ),
      )
      ..registerFactory(
        () => SaveFieldsUseCase(caseRepository: getIt<CaseRepository>()),
      )
      ..registerFactory(
        () => RenderDocumentUseCase(
          documentRepository: getIt<DocumentRepository>(),
        ),
      )
      ..registerFactory(
        () => FetchDocumentFileUseCase(
          documentRepository: getIt<DocumentRepository>(),
          clock: const SystemAppClock(),
        ),
      )
      ..registerFactory(
        () => SaveDocumentUseCase(
          fileSaveService: getIt<FileSaveService>(),
          reporter: getIt<PreparedDocumentsReporter>(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<DocumentBloc, DocumentTarget, void>((target, _) {
        // Один сервис на экран: «Поделиться» пишет файл, блок его удаляет.
        final shareFiles = getIt<ShareFileService>();

        return DocumentBloc(
          target: target,
          loadDocument: getIt<LoadDocumentUseCase>(),
          saveFields: getIt<SaveFieldsUseCase>(),
          renderDocument: getIt<RenderDocumentUseCase>(),
          fetchFile: getIt<FetchDocumentFileUseCase>(),
          saveDocument: getIt<SaveDocumentUseCase>(),
          shareDocument: ShareDocumentUseCase(
            shareFileService: shareFiles,
            reporter: getIt<PreparedDocumentsReporter>(),
          ),
          shareFiles: shareFiles,
          logger: getIt<Logger>(),
        );
      });
  }
}
