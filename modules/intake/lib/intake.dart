/// Анкета S4.1–S4.5: экраны шагов, черновик дела локально, merge-patch
/// фактов и фоновая отправка.
///
/// Навигации наружу — корень анкеты (`IntakeFlowScreen`), экраны шагов
/// и интерфейсы их роутеров; реализации роутеров живут в модуле навигации.
library;

export 'data/service/intake_local_reset.dart';
export 'data/service/intake_session_opened_listener.dart';
export 'di/intake_di_module.dart';
export 'di/intake_shared_di_module.dart';
export 'domain/entities/child_draft.dart';
export 'domain/entities/enforcement_draft.dart';
export 'domain/entities/field_value.dart';
export 'domain/entities/intake_draft.dart';
export 'domain/entities/intake_mode.dart';
export 'domain/entities/intake_step.dart';
export 'domain/entities/parties_draft.dart';
export 'domain/entities/sync_outcome.dart';
export 'domain/entities/writ_draft.dart';
export 'domain/failures/intake_failure.dart';
export 'domain/legal_share.dart';
export 'domain/repository_interfaces/intake_draft_repository.dart';
export 'domain/services/intake_sync_service.dart';
export 'domain/usecases/clear_intake_draft_use_case.dart';
export 'domain/usecases/read_intake_draft_use_case.dart';
export 'domain/usecases/save_intake_step_use_case.dart';
export 'domain/usecases/sync_intake_draft_use_case.dart';
export 'presentation/children/children_screen.dart';
export 'presentation/enforcement/enforcement_screen.dart';
export 'presentation/flow/intake_flow_screen.dart';
export 'presentation/parties/parties_screen.dart';
export 'presentation/shared/intake_dialogs.dart';
export 'presentation/submissions/submissions_screen.dart';
export 'presentation/writ/writ_screen.dart';
export 'router/intake_flow_router.dart';
export 'router/intake_step_router.dart';
