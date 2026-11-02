import 'dart:async';
import 'dart:convert';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:intake/data/storage/intake_storage_key.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';
import 'package:intake/domain/failures/intake_failure.dart';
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

  /// Новая очередь записей — только для widget-тестов.
  ///
  /// Очередь статическая и живёт в зоне, где её создали. `testWidgets`
  /// крутит каждый тест в своей fake-зоне: хвост очереди из прошлого теста
  /// в новой не выполнится никогда, и первая же запись повиснет. В приложении
  /// зона одна — там очередь не сбрасывают.
  @visibleForTesting
  static void resetQueue() => _queue = Future<void>.value();

  /// Не прочиталось, не разобралось, чужая установка — черновика нет.
  /// Анкета начинается заново; падать здесь нельзя (D45).
  @override
  Future<IntakeDraft?> read() async => (await _readValid())?.draft;

  @override
  Future<(IntakeDraft, IntakeSyncState)?> readForSync({
    bool strict = false,
  }) async {
    if (strict) {
      final unreadable = (await _load()).unreadable;
      if (unreadable != null) {
        throw IntakeDraftNotReadFailure(cause: unreadable);
      }
    }
    final envelope = await _readValid();

    return envelope == null ? null : (envelope.draft, envelope.sync);
  }

  @override
  Future<void> save(
    IntakeDraft draft, {
    bool replaceCompletedSteps = false,
  }) => _exclusive(() async {
    final loaded = await _load();
    final unreadable = loaded.unreadable;

    // Хранилище не открылось: писать вслепую нельзя — затёрли бы `case_id`
    // и ключ идемпотентности, и следующая отправка создала бы второе дело.
    if (unreadable != null) {
      throw IntakeDraftNotSavedFailure(cause: unreadable);
    }

    final stored = loaded.envelope;

    try {
      final install =
          _localStorage.getString(IntakeStorageKey.draftInstall) ??
          await _createInstallMark();
      final sync = stored?.sync ?? IntakeSyncState(idempotencyKey: _uuid.v4());

      await _write(
        _Envelope(
          install: install,
          draft: replaceCompletedSteps
              ? draft
              : draft.copyWith(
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
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик анкеты не записан');

      throw IntakeDraftNotSavedFailure(cause: error);
    }
  });

  @override
  Future<void> markCreateSent({required String idempotencyKey}) =>
      _updateSync(idempotencyKey, (sync) => sync.copyWith(createSent: true));

  @override
  Future<void> markStartedAsGuest({required String idempotencyKey}) =>
      _updateSync(
        idempotencyKey,
        (sync) => sync.copyWith(startedAsGuest: true),
      );

  @override
  Future<void> markSent({
    required String idempotencyKey,
    required int revision,
    required CaseRef sentCase,
    bool applied = true,
  }) => _updateSync(idempotencyKey, (sync) {
    // Флаг снимается, только если сервер применил именно эту ревизию:
    // пока летел запрос, могли сохранить следующий шаг, а повтор `POST`
    // сервер не применяет вовсе (D45).
    final isDelivered = applied && sync.revision == revision;

    return sync.copyWith(
      caseId: sentCase.id,
      caseTitle: sentCase.title,
      hasPendingChanges: sync.hasPendingChanges && !isDelivered,
    );
  });

  /// Правка состояния отправки своего черновика. Черновика нет, он не
  /// прочитался или это уже другой черновик (другой ключ — после `clear`
  /// ревизии начинаются заново) — ничего не пишет: чужое не трогаем,
  /// стёртое не воскрешаем.
  Future<void> _updateSync(
    String idempotencyKey,
    IntakeSyncState Function(IntakeSyncState sync) update,
  ) => _exclusive(() async {
    final stored = (await _load()).envelope;

    if (stored == null || stored.sync.idempotencyKey != idempotencyKey) {
      return;
    }

    await _write(stored.withSync(update(stored.sync)));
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
      // Хранилище не открылось — не стираем и поверх не пишем: данные
      // могут быть целы. Чтение отдаёт «черновика нет», запись падает.
      _logger.error(error, stackTrace, message: 'Черновик анкеты не прочитан');

      return _Loaded.unreadable(error);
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

/// Итог чтения: конверт, «пусто», мусор, который надо стереть, или хранилище
/// не открылось ([unreadable] — причина).
class _Loaded {
  const _Loaded(this.envelope) : isGarbage = false, unreadable = null;

  const _Loaded.empty() : envelope = null, isGarbage = false, unreadable = null;

  const _Loaded.garbage()
    : envelope = null,
      isGarbage = true,
      unreadable = null;

  const _Loaded.unreadable(Object this.unreadable)
    : envelope = null,
      isGarbage = false;

  final _Envelope? envelope;
  final bool isGarbage;
  final Object? unreadable;
}
