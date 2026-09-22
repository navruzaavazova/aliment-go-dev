import 'dart:async';
import 'dart:convert';

import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:situation/data/storage/situation_storage_key.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';

/// Черновики S5 — одной JSON-строкой в `SecureStorage`:
/// `{install, drafts: {case_id: черновик}}`. Текст ситуации — ПДн.
///
/// Битое, от прошлой установки — «черновиков нет», мусор стирается; крашем
/// это не кончается. Хранилище не открылось — чтение отдаёт «нет черновика»,
/// а запись не идёт: поверх непрочитанного затёрлись бы черновики других дел.
/// Сбой записи — в лог: черновик — удобство, экран без него работает. В лог
/// идут только типы ошибок: ни текст, ни `message`, ни их обрывки из
/// `FormatException` туда не попадают.
///
/// Записи идут строго по одной ([_exclusive]) — очередь общая на все
/// экземпляры: репозиторий живёт и в скоупе экрана, и в корне (сброс).
class SituationDraftRepositoryImpl implements SituationDraftRepository {
  const SituationDraftRepositoryImpl({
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
  static const _draftsKey = 'drafts';

  static Future<void> _queue = Future<void>.value();

  /// Новая очередь записей — только для widget-тестов: у каждого `testWidgets`
  /// своя fake-зона, и хвост очереди прошлого теста в новой не выполнится.
  @visibleForTesting
  static void resetQueue() => _queue = Future<void>.value();

  /// Чтение — тоже в очереди: оно может стереть мусор, и стирать надо
  /// не посреди чужой записи.
  @override
  Future<SituationDraft?> read(String caseId) =>
      _exclusive(() async => (await _load()).drafts?[caseId]);

  @override
  Future<void> saveInput(
    String caseId, {
    required String text,
    required Set<SituationHint> hints,
  }) => _update(
    caseId,
    (stored) =>
        (stored ?? const SituationDraft()).withInput(text: text, hints: hints),
  );

  @override
  Future<void> markSending(String caseId, SituationDraft draft) =>
      _update(caseId, (_) => draft);

  @override
  Future<void> forgetSending(String caseId) =>
      _update(caseId, (stored) => stored?.withoutSending());

  @override
  Future<void> remove(String caseId) => _update(caseId, (_) => null);

  @override
  Future<void> rebind({required String from, required String to}) =>
      _exclusive(() async {
        final loaded = await _load();
        final drafts = loaded.drafts;
        if (loaded.isUnreadable || drafts == null) return;

        final moving = drafts[from];
        if (moving == null) return;

        try {
          await _write(
            Map<String, SituationDraft>.of(drafts)
              ..remove(from)
              ..putIfAbsent(to, () => moving),
          );
        } on Object catch (error, stackTrace) {
          _logger.error(
            error.runtimeType,
            stackTrace,
            message: 'Черновик ситуации не перенесён к делу',
          );
        }
      });

  @override
  Future<void> clear() => _exclusive(() async {
    try {
      await _delete();
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновики ситуации не стёрты');
    }
  });

  /// Правка черновика одного дела; `null` из [change] — стереть его.
  /// Пустой черновик без отправки не хранится.
  Future<void> _update(
    String caseId,
    SituationDraft? Function(SituationDraft? stored) change,
  ) => _exclusive(() async {
    final loaded = await _load();
    // Не прочиталось — не пишем: затёрли бы черновики других дел.
    if (loaded.isUnreadable) return;

    try {
      final drafts = Map<String, SituationDraft>.of(loaded.drafts ?? {});
      final draft = change(drafts[caseId]);

      if (draft == null || (draft.isEmpty && draft.idempotencyKey == null)) {
        drafts.remove(caseId);
      } else {
        drafts[caseId] = draft;
      }

      await _write(drafts);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Черновик ситуации не записан',
      );
    }
  });

  /// Черновики, если они наши и читаются. Мусор стирается и читается как
  /// «черновиков нет»; не открылось хранилище — [_Loaded.unreadable].
  Future<_Loaded> _load() async {
    final String? raw;

    try {
      raw = await _secureStorage.getValue(SituationStorageKey.drafts);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Черновики ситуации не прочитаны',
      );

      return const _Loaded.unreadable();
    }

    if (raw == null) return const _Loaded(null);

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final install = _localStorage.getString(
        SituationStorageKey.draftsInstall,
      );

      if (install == null || json[_installKey] != install) {
        _logger.info('Черновики ситуации от прошлой установки — стираем');
        await _delete();

        return const _Loaded(null);
      }

      final drafts = json[_draftsKey] as Map<String, dynamic>;

      return _Loaded(
        drafts.map(
          (caseId, draft) => MapEntry(
            caseId,
            SituationDraft.fromJson(draft as Map<String, dynamic>),
          ),
        ),
      );
    } on Object catch (error, stackTrace) {
      // Тип, а не сама ошибка: `FormatException` несёт обрывок строки —
      // текста ситуации (ПДн).
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Черновики ситуации не разобраны — стираем',
      );
      await _delete();

      return const _Loaded(null);
    }
  }

  Future<void> _write(Map<String, SituationDraft> drafts) async {
    if (drafts.isEmpty) return _delete();

    final install =
        _localStorage.getString(SituationStorageKey.draftsInstall) ??
        await _createInstallMark();

    await _secureStorage.setValue(
      SituationStorageKey.drafts,
      jsonEncode({
        _installKey: install,
        _draftsKey: drafts.map(
          (caseId, draft) => MapEntry(caseId, draft.toJson()),
        ),
      }),
    );
  }

  Future<void> _delete() async {
    await _secureStorage.deleteValue(SituationStorageKey.drafts);
    await _localStorage.remove(SituationStorageKey.draftsInstall);
  }

  Future<String> _createInstallMark() async {
    final mark = _uuid.v4();

    await _localStorage.setString(SituationStorageKey.draftsInstall, mark);

    return mark;
  }

  /// Выполнить [operation], когда закончатся все начатые раньше записи.
  static Future<T> _exclusive<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then(
      (_) => Future<void>.value(),
      onError: (Object _) => Future<void>.value(),
    );

    return result;
  }
}

/// Итог чтения: черновики (`null` — их нет) или хранилище не открылось.
class _Loaded {
  const _Loaded(this.drafts) : isUnreadable = false;

  const _Loaded.unreadable() : drafts = null, isUnreadable = true;

  final Map<String, SituationDraft>? drafts;
  final bool isUnreadable;
}
