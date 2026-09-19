import 'package:debug_service/domain/entities/debug_config.dart';

/// Настройки дебага, переживающие перезапуск приложения.
/// Читается синхронно: адрес сервера нужен при сборке `Dio`, до первого кадра.
abstract interface class DebugConfigStorage {
  /// Ничего не сохранено — дефолтный [DebugConfig].
  DebugConfig read();

  Future<void> save(DebugConfig config);
}
