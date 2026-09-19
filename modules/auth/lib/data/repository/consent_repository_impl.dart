import 'package:auth/data/storage/auth_storage_key.dart';
import 'package:auth/domain/entities/consent.dart';
import 'package:auth/domain/repository_interfaces/consent_repository.dart';
import 'package:common_base/storage.dart';

/// Согласие с дисклеймером — в `LocalStorage`: флаг и версия, не ПДн.
///
/// Нечитаемая запись (нет одного из ключей, битое число или дата) — это
/// «согласия нет»: S0 показывается снова, а не падает старт.
class ConsentRepositoryImpl implements ConsentRepository {
  const ConsentRepositoryImpl({required this._storage});

  final LocalStorage _storage;

  @override
  Future<Consent?> read() async {
    final version = int.tryParse(
      _storage.getString(AuthStorageKey.consentVersion) ?? '',
    );
    final acceptedAt = DateTime.tryParse(
      _storage.getString(AuthStorageKey.consentAcceptedAt) ?? '',
    );
    if (version == null || acceptedAt == null) return null;

    return Consent(version: version, acceptedAt: acceptedAt);
  }

  /// Дата пишется первой: оборвись запись посередине — без версии согласие
  /// не прочитается, и S0 покажется снова, а не пропустится.
  @override
  Future<void> accept(Consent consent) async {
    await _storage.setString(
      AuthStorageKey.consentAcceptedAt,
      consent.acceptedAt.toUtc().toIso8601String(),
    );
    await _storage.setString(
      AuthStorageKey.consentVersion,
      '${consent.version}',
    );
  }

  @override
  Future<void> clear() async {
    await _storage.remove(AuthStorageKey.consentVersion);
    await _storage.remove(AuthStorageKey.consentAcceptedAt);
  }
}
