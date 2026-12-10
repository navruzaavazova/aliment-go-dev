/// Доменное ядро Alimentgo: модели фактов дела и правила, не зависящие
/// от платформы.
///
/// Чистый Dart, без Flutter и плагинов — намеренно (D16, D46): ядро клиента —
/// модели контракта и расчёты для экранов (D87). Сроки считает и бэкенд — по тому
/// же календарю `contract/calendar/` и эталонным векторам `contract/vectors/`
/// (D88). `Pseudonymizer`, `TurnValidator` и `PromptBuilder` — на бэкенде.
library;

export 'calendar/production_calendar_year.dart';
export 'calendar/ru_production_calendar_2026.dart';
export 'calendar/ru_production_calendar_2027.dart';
export 'domain/child_age.dart';
export 'domain/deadline_anchors.dart';
export 'domain/deadline_resolver.dart';
export 'domain/fssp_region_site.dart';
export 'domain/fssp_sites.dart';
export 'domain/plan_submissions.dart';
export 'domain/ru_region.dart';
export 'domain/ru_regions.dart';
export 'domain/working_day_calendar.dart';
export 'domain/writ_initiation_deadline.dart';
export 'json/date_only_json.dart';
export 'json/year_month_json.dart';
export 'models/alimony.dart';
export 'models/bailiff_work.dart';
export 'models/child.dart';
export 'models/creditor.dart';
export 'models/debt.dart';
export 'models/debtor.dart';
export 'models/debtor_profile.dart';
export 'models/enforcement.dart';
export 'models/enums/alimony_kind.dart';
export 'models/enums/block_state.dart';
export 'models/enums/closed_reason.dart';
export 'models/enums/deadline_from.dart';
export 'models/enums/deadline_kind.dart';
export 'models/enums/document_on_hand.dart';
export 'models/enums/employment.dart';
export 'models/enums/enforcement_status.dart';
export 'models/enums/has_property.dart';
export 'models/enums/hiding_signs.dart';
export 'models/enums/plan_algorithm.dart';
export 'models/enums/plan_phase.dart';
export 'models/enums/refusal_kind.dart';
export 'models/enums/response_doc_kind.dart';
export 'models/enums/response_essence.dart';
export 'models/enums/spouse_property_kind.dart';
export 'models/enums/step_kind.dart';
export 'models/enums/step_link.dart';
export 'models/enums/stop_reason.dart';
export 'models/enums/submission_channel.dart';
export 'models/enums/submission_response.dart';
export 'models/enums/works_served.dart';
export 'models/enums/writ_lost.dart';
export 'models/enums/writ_type.dart';
export 'models/enums/yes_no_unknown.dart';
export 'models/facts.dart';
export 'models/liability.dart';
export 'models/month_period.dart';
export 'models/osp.dart';
export 'models/period.dart';
export 'models/plan/deadline.dart';
export 'models/plan/plan.dart';
export 'models/plan/plan_block.dart';
export 'models/plan/plan_document.dart';
export 'models/plan/plan_document_lookup.dart';
export 'models/plan/plan_shown_documents.dart';
export 'models/plan/plan_step.dart';
export 'models/plan/plan_warning.dart';
export 'models/plan/step_alternative.dart';
export 'models/plan/step_condition.dart';
export 'models/submission.dart';
export 'models/ufssp.dart';
export 'models/writ.dart';
export 'models/year_month.dart';
export 'models/year_period.dart';
