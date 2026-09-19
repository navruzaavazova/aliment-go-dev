import 'package:auth/data/repository/consent_repository_impl.dart';
import 'package:auth/data/repository/registration_draft_repository_impl.dart';
import 'package:common_base/storage.dart';

/// Сброс локального состояния входа — для пункта «Сбросить сессию»
/// в дебаг-меню: согласие с дисклеймером и черновик регистрации.
///
/// Токены не трогает: их чистит рестарт приложения (`AppRestarter`), который
/// дебаг-меню зовёт следом. Собирается в корне приложения из его хранилищ —
/// у модуля в этот момент своего скоупа нет.
class AuthLocalReset {
  AuthLocalReset({
    required LocalStorage localStorage,
    required SecureStorage secureStorage,
  }) : _consent = ConsentRepositoryImpl(storage: localStorage),
       _draft = RegistrationDraftRepositoryImpl(storage: secureStorage);

  final ConsentRepositoryImpl _consent;
  final RegistrationDraftRepositoryImpl _draft;

  Future<void> reset() async {
    await _consent.clear();
    await _draft.clear();
  }
}
