/// Документ S9 (AG-0021, D61): паспорт документа плана из каталога,
/// дозаполнение полей шаблона, сборка .docx на бэкенде, «Скачать»
/// и «Поделиться», «шаблон готовится», отметка подачи (AG-0022). Дело и документы — `case_data`,
/// каталог — `reference`.
library;

export 'di/document_di_module.dart';
export 'domain/entities/document_target.dart';
export 'domain/entities/mark_submission_outcome.dart';
export 'presentation/document_screen.dart';
export 'router/document_router.dart';
