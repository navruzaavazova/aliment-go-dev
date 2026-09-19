import 'package:auth/data/storage/auth_storage_key.dart';
import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/repository_interfaces/registration_draft_repository.dart';
import 'package:common_base/storage.dart';

/// Черновик регистрации — почта в `SecureStorage`: это ПДн, а `LocalStorage`
/// — для флагов. Пароль сюда не попадает никогда (SPEC §6).
class RegistrationDraftRepositoryImpl implements RegistrationDraftRepository {
  const RegistrationDraftRepositoryImpl({required this._storage});

  final SecureStorage _storage;

  /// Сохранённое, но уже нераспознаваемое значение (правила адреса
  /// поменялись) — черновика нет.
  @override
  Future<Email?> readEmail() async {
    final value = await _storage.getValue(AuthStorageKey.registrationEmail);

    return value == null ? null : Email.tryParse(value);
  }

  @override
  Future<void> saveEmail(Email email) =>
      _storage.setValue(AuthStorageKey.registrationEmail, email.value);

  @override
  Future<void> clear() =>
      _storage.deleteValue(AuthStorageKey.registrationEmail);
}
