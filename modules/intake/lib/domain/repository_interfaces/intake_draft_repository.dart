import 'package:intake/domain/entities/intake_draft.dart';

/// Черновик анкеты в локальном хранилище.
///
/// Читается ровно один раз при входе в анкету, пишется раз в шаг.
abstract interface class IntakeDraftRepository {
  /// Черновик или `null`, если его нет. Битый JSON, черновик прошлой
  /// установки и сбой чтения — тоже `null`: анкета начинается заново,
  /// а не падает (D45).
  Future<IntakeDraft?> read();

  Future<void> save(IntakeDraft draft);

  Future<void> clear();
}
