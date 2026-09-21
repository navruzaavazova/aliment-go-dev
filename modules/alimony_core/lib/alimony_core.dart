/// Доменное ядро Alimentgo: модели фактов дела и правила, не зависящие
/// от платформы.
///
/// Чистый Dart, без Flutter и плагинов — намеренно (D16, D46): в основном
/// проекте ядро переезжает на бэкенд или служит эталоном порта. Сюда же придут
/// `Pseudonymizer`, `TurnValidator`, `WorkingDayCalendar` и `PromptBuilder`.
library;

export 'domain/child_age.dart';
export 'json/date_only_json.dart';
export 'models/alimony.dart';
export 'models/child.dart';
export 'models/creditor.dart';
export 'models/debt.dart';
export 'models/debtor.dart';
export 'models/enforcement.dart';
export 'models/enums/alimony_kind.dart';
export 'models/enums/enforcement_status.dart';
export 'models/enums/submission_channel.dart';
export 'models/enums/submission_response.dart';
export 'models/enums/writ_type.dart';
export 'models/enums/yes_no_unknown.dart';
export 'models/facts.dart';
export 'models/osp.dart';
export 'models/submission.dart';
export 'models/writ.dart';
