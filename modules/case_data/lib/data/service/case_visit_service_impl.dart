import 'dart:convert';

import 'package:case_data/data/storage/case_storage_key.dart';
import 'package:case_data/domain/services/case_visit_service.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Отметки «последнее открытое» одной JSON-строкой в `LocalStorage`:
/// `{case_id: ISO 8601 UTC}`; пометки «перенесено из гостя» — второй:
/// `[case_id]` (D69).
///
/// Отметка — удобство, как кэш справочников: битая читается как «отметок
/// нет» и стирается, сбой записи уходит в лог, а не наверх. После выхода
/// из сессии отметки чужие — их стирает `CaseLocalReset`.
///
/// Чтение-и-запись идут по одной ([_exclusive]): две отметки подряд иначе
/// перетёрли бы друг друга. Очередь — у экземпляра, поэтому сервис в DI —
/// одиночка.
class CaseVisitServiceImpl implements CaseVisitService {
  CaseVisitServiceImpl({
    required this._localStorage,
    required this._clock,
    required this._logger,
  });

  final LocalStorage _localStorage;
  final AppClock _clock;
  final Logger _logger;

  static const _key = CaseStorageKey.visits;
  static const _transferredKey = CaseStorageKey.transferred;

  Future<void> _queue = Future<void>.value();

  @override
  Future<void> markOpened(String caseId) => _exclusive(() async {
    final visits = await lastOpened();
    visits[caseId] = _clock.now();
    await _write(visits, failure: 'Отметка дела не записана');
  });

  @override
  Future<void> retainOnly(Set<String> caseIds) => _exclusive(() async {
    final visits = await lastOpened();
    final before = visits.length;
    visits.removeWhere((caseId, _) => !caseIds.contains(caseId));
    if (visits.length != before) {
      await _write(visits, failure: 'Отметки дел не почищены');
    }

    final marks = await transferred();
    final kept = marks.intersection(caseIds);
    if (kept.length != marks.length) {
      await _writeTransferred(kept, failure: 'Пометки дел не почищены');
    }
  });

  /// Дело удалено (AG-0031): его отметка и пометка больше не нужны.
  @override
  Future<void> forget(String caseId) => _exclusive(() async {
    final visits = await lastOpened();
    if (visits.remove(caseId) != null) {
      await _write(visits, failure: 'Отметка удалённого дела не стёрта');
    }

    final marks = await transferred();
    if (marks.remove(caseId)) {
      await _writeTransferred(
        marks,
        failure: 'Пометка удалённого дела не снята',
      );
    }
  });

  @override
  Future<void> markTransferred(String caseId) => _exclusive(() async {
    final marks = await transferred();
    if (!marks.add(caseId)) return;

    await _writeTransferred(marks, failure: 'Пометка дела не записана');
  });

  @override
  Future<void> clearTransferred(String caseId) => _exclusive(() async {
    final marks = await transferred();
    if (!marks.remove(caseId)) return;

    await _writeTransferred(marks, failure: 'Пометка дела не снята');
  });

  @override
  Future<Set<String>> transferred() async {
    try {
      final raw = _localStorage.getString(_transferredKey);
      if (raw == null) return {};

      return {for (final id in jsonDecode(raw) as List<dynamic>) id as String};
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Пометки дел не разобраны');
      await _remove(_transferredKey, failure: 'Пометки дел не стёрты');

      return {};
    }
  }

  Future<void> _writeTransferred(
    Set<String> marks, {
    required String failure,
  }) async {
    try {
      if (marks.isEmpty) {
        await _localStorage.remove(_transferredKey);
      } else {
        await _localStorage.setString(_transferredKey, jsonEncode([...marks]));
      }
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: failure);
    }
  }

  Future<void> _write(
    Map<String, DateTime> visits, {
    required String failure,
  }) async {
    try {
      await _localStorage.setString(
        _key,
        jsonEncode({
          for (final MapEntry(:key, :value) in visits.entries)
            key: value.toUtc().toIso8601String(),
        }),
      );
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: failure);
    }
  }

  Future<void> _exclusive(Future<void> Function() operation) {
    final result = _queue.then((_) => operation());
    // Сбой одной операции не рвёт очередь: следующая всё равно выполнится.
    // Сам сбой получает вызывающий через [result].
    _queue = result.then<void>((_) => null, onError: (Object _) => null);

    return result;
  }

  @override
  Future<Map<String, DateTime>> lastOpened() async {
    try {
      final raw = _localStorage.getString(_key);
      if (raw == null) return {};

      final json = jsonDecode(raw) as Map<String, dynamic>;

      return {
        for (final MapEntry(:key, :value) in json.entries)
          key: DateTime.parse(value as String),
      };
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Отметки дел не разобраны');
      // Только свой ключ: гостевые пометки лежат отдельно и целы.
      await _remove(_key, failure: 'Отметки дел не стёрты');

      return {};
    }
  }

  /// Стереть все отметки и пометки.
  Future<void> clear() async {
    await _remove(_key, failure: 'Отметки дел не стёрты');
    await _remove(_transferredKey, failure: 'Пометки дел не стёрты');
  }

  Future<void> _remove(CaseStorageKey key, {required String failure}) async {
    try {
      await _localStorage.remove(key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: failure);
    }
  }
}
