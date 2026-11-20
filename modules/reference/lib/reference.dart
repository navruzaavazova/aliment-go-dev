/// Справочники с бэкенда — эндпоинты тега `reference`: банк вопросов
/// (AG-0014) и каталог документов (AG-0015) с кэшем на устройстве по `version`,
/// справочные файлы клиента (PDF иска, AG-0047) на устройстве.
///
/// Доменный модуль, а не фича (D46, D54): банк нужен S7, каталог — S8,
/// а друг от друга фичи зависеть не могут. Образец — `modules/case_data`.
library;

export 'di/reference_di_module.dart';
export 'domain/entities/catalog.dart';
export 'domain/entities/guide_file.dart';
export 'domain/entities/question.dart';
export 'domain/entities/question_bank.dart';
export 'domain/entities/question_block.dart';
export 'domain/repository_interfaces/catalog_repository.dart';
export 'domain/repository_interfaces/guide_repository.dart';
export 'domain/repository_interfaces/question_bank_repository.dart';
