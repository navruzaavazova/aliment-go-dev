/// Дебаг-инструменты dev-сборок: лента логов (Talker), HTTP-инспектор (Alice),
/// смена сервера (dev / prod / custom), встроенные моки фич, демо-дела спецблоков
/// на Mockoon (AG-0059) и прокси.
///
/// Всё за гейтом `DebugAvailability`: в prod-сборке `HttpInspector` —
/// заглушка, кнопки нет, сохранённые окружение и прокси игнорируются.
///
/// `talker` реэкспортируется: `Talker` нужен в сигнатурах bootstrap
/// и core-модуля приложения, отдельная зависимость им не нужна.
library;

export 'package:talker/talker.dart';

export 'data/logging/app_talker.dart';
export 'data/network/demo_cases_interceptor.dart';
export 'data/network/proxy_http_overrides.dart';
export 'di/debug_di_module.dart';
export 'domain/debug_availability.dart';
export 'domain/entities/debug_config.dart';
export 'domain/entities/server_presets.dart';
export 'domain/services/app_restarter.dart';
export 'domain/services/debug_config_storage.dart';
export 'domain/services/http_inspector.dart';
export 'domain/services/server_environment_resolver.dart';
export 'presentation/overlay/debug_overlay.dart';
export 'presentation/screen/debug_menu_entry.dart';
export 'presentation/screen/debug_screen.dart';
