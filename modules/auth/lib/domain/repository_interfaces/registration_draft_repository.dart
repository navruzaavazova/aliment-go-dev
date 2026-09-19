import 'package:auth/domain/entities/email.dart';

/// Черновик регистрации — только почта (SPEC §6): переживает перезапуск,
/// пароль — никогда.
abstract interface class RegistrationDraftRepository {
  /// Почта из черновика; `null` — черновика нет.
  Future<Email?> readEmail();

  Future<void> saveEmail(Email email);

  Future<void> clear();
}
