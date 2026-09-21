import 'dart:convert';
import 'dart:math';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Черновик анкеты — одной JSON-строкой в `SecureStorage`: ФИО, адреса
/// и дети это ПДн (D45).
///
/// Рядом с черновиком лежит метка установки: её копия — в `LocalStorage`.
/// Не совпали — черновик от прошлой установки (на iOS keychain её переживает,
/// `SharedPreferences` нет), и он стирается. Когда у приложения появится id
/// пользователя, меткой станет он — сейчас его просто нет.
class IntakeDraftRepositoryImpl implements IntakeDraftRepository {
  const IntakeDraftRepositoryImpl({
    required this._secureStorage,
    required this._localStorage,
    required this._logger,
  });

  final SecureStorage _secureStorage;
  final LocalStorage _localStorage;
  final Logger _logger;

  static const _installKey = 'install';
  static const _draftKey = 'draft';
  static const _installBytes = 16;

  /// Не прочиталось, не разобралось, чужая установка — черновика нет.
  /// Анкета начинается заново; падать здесь нельзя (D45).
  @override
  Future<IntakeDraft?> read() async {
    final String? raw;

    try {
      raw = await _secureStorage.getValue(IntakeStorageKey.draft);
    } on Object catch (error, stackTrace) {
      // Хранилище не открылось — молчим и не стираем: данные могут быть целы.
      _logger.error(error, stackTrace, message: 'Черновик анкеты не прочитан');

      return null;
    }

    if (raw == null) return null;

    final install = _localStorage.getString(IntakeStorageKey.draftInstall);

    try {
      final envelope = jsonDecode(raw) as Map<String, dynamic>;

      if (install == null || envelope[_installKey] != install) {
        _logger.info('Черновик анкеты от прошлой установки — стираем');
        await clear();

        return null;
      }

      return IntakeDraft.fromJson(envelope[_draftKey] as Map<String, dynamic>);
    } on Object catch (error, stackTrace) {
      // Разобрать не вышло: формат черновика поменялся или значение битое.
      // Такое не чинится — стираем, чтобы не читать это каждый вход.
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик анкеты не разобран — стираем',
      );
      await clear();

      return null;
    }
  }

  @override
  Future<void> save(IntakeDraft draft) async {
    final install =
        _localStorage.getString(IntakeStorageKey.draftInstall) ??
        await _createInstallMark();

    await _secureStorage.setValue(
      IntakeStorageKey.draft,
      jsonEncode({_installKey: install, _draftKey: draft.toJson()}),
    );
  }

  @override
  Future<void> clear() async {
    await _secureStorage.deleteValue(IntakeStorageKey.draft);
    await _localStorage.remove(IntakeStorageKey.draftInstall);
  }

  Future<String> _createInstallMark() async {
    final random = Random.secure();
    final mark = List.generate(
      _installBytes,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();

    await _localStorage.setString(IntakeStorageKey.draftInstall, mark);

    return mark;
  }
}
