/// Домен дела: состояние дела (`facts`) на сервере, его ходы и документы —
/// эндпоинты `cases`, `turns`, `plan`, `documents` и `history` в `proposed`; и то,
/// что о делах знает устройство: отметки «открыто» и черновик анкеты (D68).
///
/// Доменный модуль, а не фича (D46): от него зависят анкета, список дел,
/// ситуация и план, а друг от друга фичи зависеть не могут. Образец —
/// `modules/tokens`.
library;

export 'data/service/case_list_cache_reset.dart';
export 'data/service/case_local_reset.dart';
export 'data/service/case_removal_queue_impl.dart';
export 'di/case_di_module.dart';
export 'domain/block_questions/answered_fact.dart';
export 'domain/block_questions/block_question_rules.dart';
export 'domain/case_deadline_anchors.dart';
export 'domain/entities/case.dart';
export 'domain/entities/case_digest.dart';
export 'domain/entities/case_history_item.dart';
export 'domain/entities/case_history_page.dart';
export 'domain/entities/case_patch.dart';
export 'domain/entities/case_ref.dart';
export 'domain/entities/case_removal.dart';
export 'domain/entities/case_status.dart';
export 'domain/entities/case_summary.dart';
export 'domain/entities/clarification.dart';
export 'domain/entities/exit_reason.dart';
export 'domain/entities/facts_patch.dart';
export 'domain/entities/last_turn.dart';
export 'domain/entities/missing_field.dart';
export 'domain/entities/nearest_reply.dart';
export 'domain/entities/next_action.dart';
export 'domain/entities/next_action_kind.dart';
export 'domain/entities/plan_status.dart';
export 'domain/entities/prepared_documents_action.dart';
export 'domain/entities/question_answer.dart';
export 'domain/entities/raw_facts.dart';
export 'domain/entities/rendered_document.dart';
export 'domain/entities/submission_due.dart';
export 'domain/entities/submission_tab.dart';
export 'domain/entities/submission_track.dart';
export 'domain/entities/turn.dart';
export 'domain/entities/turn_digest.dart';
export 'domain/entities/turn_failure_code.dart';
export 'domain/entities/turn_input.dart';
export 'domain/entities/turn_result.dart';
export 'domain/entities/turn_snapshot.dart';
export 'domain/entities/turn_stage.dart';
export 'domain/entities/turn_status.dart';
export 'domain/failures/case_archived_failure.dart';
export 'domain/failures/case_not_found_failure.dart';
export 'domain/failures/document_not_found_failure.dart';
export 'domain/failures/document_not_ready_failure.dart';
export 'domain/failures/field_validation_failure.dart';
export 'domain/failures/plan_not_found_failure.dart';
export 'domain/failures/submission_gone_failure.dart';
export 'domain/failures/template_not_found_failure.dart';
export 'domain/failures/template_unavailable_failure.dart';
export 'domain/failures/turn_in_progress_failure.dart';
export 'domain/failures/turn_not_cancellable_failure.dart';
export 'domain/failures/turn_not_found_failure.dart';
export 'domain/repository_interfaces/case_history_repository.dart';
export 'domain/repository_interfaces/case_repository.dart';
export 'domain/repository_interfaces/document_repository.dart';
export 'domain/repository_interfaces/plan_repository.dart';
export 'domain/repository_interfaces/turn_repository.dart';
export 'domain/services/case_removal_queue.dart';
export 'domain/services/case_visit_service.dart';
export 'domain/services/local_intake_draft_service.dart';
export 'domain/services/pending_case_service.dart';
export 'domain/services/prepared_documents_reporter.dart';
export 'domain/submission_tracks_summary.dart';
