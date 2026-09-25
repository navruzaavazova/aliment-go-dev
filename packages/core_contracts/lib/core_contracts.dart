/// Чистые Dart-контракты приложения: `Result`, иерархия `AppFailure`,
/// `UseCase`, json-конвертеры, extensions, `Logger`, `Clock`.
///
/// Пакет не знает про Flutter, сеть и домен.
/// `equatable` — прямая зависимость потребителей, здесь не реэкспортируется.
library;

export 'src/extensions/date_time_extension.dart';
export 'src/extensions/duration_extension.dart';
export 'src/extensions/int_extension.dart';
export 'src/extensions/list_extension.dart';
export 'src/extensions/num_extension.dart';
export 'src/extensions/string_extension.dart';
export 'src/failures/app_failure.dart';
export 'src/interfaces/to_json.dart';
export 'src/json_converters/date_time_nullable_json.dart';
export 'src/json_converters/uint8_list_json.dart';
export 'src/logging/logger.dart';
export 'src/result.dart';
export 'src/time/app_clock.dart';
export 'src/usecase/base_use_case.dart';
export 'src/usecase/empty_use_case_params.dart';
export 'src/usecase/retry_attempts_use_case_mixin.dart';
export 'src/usecase/use_case.dart';
export 'src/utils/equatable_array.dart';
export 'src/utils/expirable_mixin.dart';
export 'src/utils/try_or.dart';
