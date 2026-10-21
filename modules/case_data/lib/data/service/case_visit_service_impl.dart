import 'dart:convert';

import 'package:case_data/data/storage/case_storage_key.dart';
import 'package:case_data/domain/services/case_visit_service.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Отметки «последнее открытое» одной JSON-строкой в `LocalStorage`:
/// `{case_id: ISO 8601 UTC}`.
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
    if (visits.length == before) return;

    await _write(visits, failure: 'Отметки дел не почищены');
  });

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
      await clear();

      return {};
    }
  }

  /// Стереть все отметки.
  Future<void> clear() async {
    try {
      await _localStorage.remove(_key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Отметки дел не стёрты');
    }
  }
}
