/// Анкета S4.1–S4.6: экраны шагов, выбор региона S4.4, черновик дела
/// локально, merge-patch фактов и фоновая отправка.
///
/// Навигации наружу — анкета одним экраном (`IntakeFlowScreen`, D55)
/// и интерфейс её роутера; реализация роутера живёт в модуле навигации.
library;

export 'data/service/intake_local_reset.dart';
export 'data/service/intake_session_opened_listener.dart';
export 'di/intake_di_module.dart';
export 'di/intake_shared_di_module.dart';
export 'di/submission_form_di_module.dart';
export 'domain/entities/child_draft.dart';
export 'domain/entities/enforcement_draft.dart';
export 'domain/entities/field_value.dart';
export 'domain/entities/intake_draft.dart';
export 'domain/entities/intake_mode.dart';
export 'domain/entities/intake_step.dart';
export 'domain/entities/intake_target.dart';
export 'domain/entities/parties_draft.dart';
export 'domain/entities/sync_outcome.dart';
export 'domain/entities/writ_draft.dart';
export 'domain/failures/intake_failure.dart';
export 'domain/legal_share.dart';
export 'domain/repository_interfaces/intake_draft_repository.dart';
export 'domain/services/intake_sync_service.dart';
export 'domain/usecases/add_submission_use_case.dart';
export 'domain/usecases/clear_intake_draft_use_case.dart';
export 'domain/usecases/delete_submission_use_case.dart';
export 'domain/usecases/load_catalog_use_case.dart';
export 'domain/usecases/read_intake_draft_use_case.dart';
export 'domain/usecases/save_intake_step_use_case.dart';
export 'domain/usecases/save_submissions_use_case.dart';
export 'domain/usecases/sync_intake_draft_use_case.dart';
export 'domain/usecases/update_submission_use_case.dart';
export 'presentation/document_picker/document_picker_screen.dart';
export 'presentation/flow/intake_flow_screen.dart';
export 'presentation/region_picker/region_picker_screen.dart';
export 'presentation/shared/intake_dialogs.dart';
export 'presentation/submission_form/submission_form_args.dart';
export 'presentation/submission_form/submission_form_screen.dart';
export 'router/document_picker_router.dart';
export 'router/intake_flow_router.dart';
export 'router/region_picker_router.dart';
export 'router/submission_form_router.dart';
