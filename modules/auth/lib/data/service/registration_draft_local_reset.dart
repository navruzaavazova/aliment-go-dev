import 'package:auth/data/repository/registration_draft_repository_impl.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';

/// Черновик регистрации — почта прошлого человека — стирается вместе
/// с сессией: выход, удаление аккаунта, 401 через сутки (D71).
///
/// Собирается в корне приложения из его хранилищ. Согласие с дисклеймером
/// не трогает: оно у устройства, а не у аккаунта.
class RegistrationDraftLocalReset implements LocalDataReset {
  RegistrationDraftLocalReset({required SecureStorage secureStorage})
    : _draft = RegistrationDraftRepositoryImpl(storage: secureStorage);

  final RegistrationDraftRepositoryImpl _draft;

  @override
  Future<void> clear() => _draft.clear();
}
