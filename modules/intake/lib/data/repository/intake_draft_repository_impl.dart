import 'dart:async';
import 'dart:convert';

import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Черновик анкеты и состояние его отправки — одной JSON-строкой
/// в `SecureStorage`: ФИО, адреса и дети это ПДн (D45).
///
/// Рядом с черновиком лежит метка установки: её копия — в `LocalStorage`.
/// Не совпали — черновик от прошлой установки (на iOS keychain её переживает,
/// `SharedPreferences` нет), и он стирается. Когда у приложения появится id
/// пользователя, меткой станет он — сейчас его просто нет.
///
/// Записи идут строго по одной ([_exclusive]): сохранение шага, ответ сервера
/// и стирание читают конверт и пишут его обратно, и без очереди один затирал бы
/// другого. Очередь — общая на все экземпляры: хранилище одно, а репозиторий
/// создаётся и в скоупе анкеты, и в корне приложения (`IntakeLocalReset`).
class IntakeDraftRepositoryImpl implements IntakeDraftRepository {
  const IntakeDraftRepositoryImpl({
    required this._secureStorage,
    required this._localStorage,
    required this._uuid,
    required this._logger,
  });

  final SecureStorage _secureStorage;
  final LocalStorage _localStorage;
  final UuidGenerator _uuid;
  final Logger _logger;

  static const _installKey = 'install';
  static const _draftKey = 'draft';
  static const _syncKey = 'sync';

  static Future<void> _queue = Future<void>.value();

  /// Не прочиталось, не разобралось, чужая установка — черновика нет.
  /// Анкета начинается заново; падать здесь нельзя (D45).
  @override
  Future<IntakeDraft?> read() async => (await _readValid())?.draft;

  @override
  Future<(IntakeDraft, IntakeSyncState)?> readForSync() async {
    final envelope = await _readValid();

    return envelope == null ? null : (envelope.draft, envelope.sync);
  }

  @override
  Future<void> save(IntakeDraft draft) => _exclusive(() async {
    final stored = (await _load()).envelope;
    final install =
        _localStorage.getString(IntakeStorageKey.draftInstall) ??
        await _createInstallMark();
    final sync = stored?.sync ?? IntakeSyncState(idempotencyKey: _uuid.v4());

    await _write(
      _Envelope(
        install: install,
        draft: draft.copyWith(
          completedSteps: {
            ...?stored?.draft.completedSteps,
            ...draft.completedSteps,
          },
        ),
        sync: sync.copyWith(
          revision: sync.revision + 1,
          hasPendingChanges: true,
        ),
      ),
    );
  });

  @override
  Future<void> markSent({required int revision, required String caseId}) =>
      _exclusive(() async {
        final stored = (await _load()).envelope;

        // Черновик стёрли, пока летел запрос (выход, конец сессии, дело
        // удалено) — воскрешать его нельзя.
        if (stored == null) return;

        final isSameRevision = stored.sync.revision == revision;

        await _write(
          stored.withSync(
            stored.sync.copyWith(
              caseId: caseId,
              // Пока летел запрос, сохранили следующий шаг: он ещё не ушёл.
              hasPendingChanges:
                  !isSameRevision && stored.sync.hasPendingChanges,
            ),
          ),
        );
      });

  @override
  Future<void> clear() => _exclusive(_delete);

  /// Конверт, если он наш и читается. Чужой или битый — стирается.
  Future<_Envelope?> _readValid() async {
    final loaded = await _load();

    if (!loaded.isGarbage) return loaded.envelope;

    // Проверка ещё раз уже в очереди: пока ждали, шаг мог записать свежий
    // черновик, и стирать надо только то, что так и осталось мусором.
    await _exclusive(() async {
      if ((await _load()).isGarbage) await _delete();
    });

    return null;
  }

  Future<_Loaded> _load() async {
    final String? raw;

    try {
      raw = await _secureStorage.getValue(IntakeStorageKey.draft);
    } on Object catch (error, stackTrace) {
      // Хранилище не открылось — молчим и не стираем: данные могут быть целы.
      _logger.error(error, stackTrace, message: 'Черновик анкеты не прочитан');

      return const _Loaded.empty();
    }

    if (raw == null) return const _Loaded.empty();

    final install = _localStorage.getString(IntakeStorageKey.draftInstall);

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;

      if (install == null || json[_installKey] != install) {
        _logger.info('Черновик анкеты от прошлой установки — стираем');

        return const _Loaded.garbage();
      }

      return _Loaded(
        _Envelope(
          install: install,
          draft: IntakeDraft.fromJson(json[_draftKey] as Map<String, dynamic>),
          sync: IntakeSyncState.fromJson(
            json[_syncKey] as Map<String, dynamic>,
          ),
        ),
      );
    } on Object catch (error, stackTrace) {
      // Формат поменялся или значение битое. Такое не чинится — стираем,
      // чтобы не читать это каждый вход.
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик анкеты не разобран — стираем',
      );

      return const _Loaded.garbage();
    }
  }

  Future<void> _write(_Envelope envelope) => _secureStorage.setValue(
    IntakeStorageKey.draft,
    jsonEncode({
      _installKey: envelope.install,
      _draftKey: envelope.draft.toJson(),
      _syncKey: envelope.sync.toJson(),
    }),
  );

  Future<void> _delete() async {
    await _secureStorage.deleteValue(IntakeStorageKey.draft);
    await _localStorage.remove(IntakeStorageKey.draftInstall);
  }

  Future<String> _createInstallMark() async {
    final mark = _uuid.v4();

    await _localStorage.setString(IntakeStorageKey.draftInstall, mark);

    return mark;
  }

  /// Выполнить [operation], когда закончатся все начатые раньше записи.
  /// Упавшая запись очередь не останавливает.
  static Future<T> _exclusive<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    // Очереди важно только, что запись закончилась, — успехом или ошибкой.
    _queue = result.then(
      (_) => Future<void>.value(),
      onError: (Object _) => Future<void>.value(),
    );

    return result;
  }
}

/// Что лежит в хранилище под ключом черновика.
class _Envelope {
  const _Envelope({
    required this.install,
    required this.draft,
    required this.sync,
  });

  final String install;
  final IntakeDraft draft;
  final IntakeSyncState sync;

  _Envelope withSync(IntakeSyncState value) =>
      _Envelope(install: install, draft: draft, sync: value);
}

/// Итог чтения: конверт, «пусто» или мусор, который надо стереть.
class _Loaded {
  const _Loaded(this.envelope) : isGarbage = false;

  const _Loaded.empty() : envelope = null, isGarbage = false;

  const _Loaded.garbage() : envelope = null, isGarbage = true;

  final _Envelope? envelope;
  final bool isGarbage;
}
