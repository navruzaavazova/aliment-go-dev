import 'dart:convert';

import 'package:case_data/data/storage/case_storage_key.dart';
import 'package:case_data/domain/services/case_visit_service.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Отметки «последнее открытое» одной JSON-строкой в `LocalStorage`:
/// `{case_id: ISO 8601 UTC}`.
///
/// Отметка — удобство, как кэш справочников: битая читается как «отметок
/// нет» и стирается, сбой записи уходит в лог, а не наверх. Он же
/// [LocalDataReset]: после выхода из сессии отметки чужие.
class CaseVisitServiceImpl implements CaseVisitService, LocalDataReset {
  const CaseVisitServiceImpl({
    required this._localStorage,
    required this._clock,
    required this._logger,
  });

  final LocalStorage _localStorage;
  final AppClock _clock;
  final Logger _logger;

  static const _key = CaseStorageKey.visits;

  @override
  Future<void> markOpened(String caseId) async {
    final visits = await lastOpened();
    visits[caseId] = _clock.now();

    try {
      await _localStorage.setString(
        _key,
        jsonEncode({
          for (final MapEntry(:key, :value) in visits.entries)
            key: value.toUtc().toIso8601String(),
        }),
      );
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Отметка дела не записана');
    }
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

  @override
  Future<void> clear() async {
    try {
      await _localStorage.remove(_key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Отметки дел не стёрты');
    }
  }
}
