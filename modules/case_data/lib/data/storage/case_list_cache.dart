import 'dart:convert';

import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/storage/case_storage_key.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Последний ответ `listCases` на устройстве (Д-104, D70): S2 без сети
/// и при 5xx показывает список отсюда, S3 без сети — шапку.
///
/// Только список — без `facts`: дела целиком с ФИО и адресами детей
/// и должника на устройстве не лежат. Но и в списке ПДн (имя должника,
/// своё название), поэтому [SecureStorage]. Стирается при 401 сразу
/// и вместе с остальными данными, когда приложение забывает человека.
///
/// Сбои хранилища наружу не идут: кэша нет — значит, показать нечего.
class CaseListCache {
  const CaseListCache({required this._storage, required this._logger});

  static const String _itemsKey = 'items';

  final SecureStorage _storage;
  final Logger _logger;

  Future<void> write(List<CaseSummaryResponse> items) async {
    try {
      await _storage.setValue(
        CaseStorageKey.casesCache,
        jsonEncode(<String, Object>{
          _itemsKey: [for (final item in items) item.toJson()],
        }),
      );
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Кэш списка дел не записан');
    }
  }

  /// `null` — кэша нет или он не читается (битый, старый формат).
  Future<List<CaseSummaryResponse>?> read() async {
    try {
      final raw = await _storage.getValue(CaseStorageKey.casesCache);
      if (raw == null) return null;

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final items = json[_itemsKey] as List<dynamic>;

      return [
        for (final item in items)
          CaseSummaryResponse.fromJson(item as Map<String, dynamic>),
      ];
    } on Object catch (error, stackTrace) {
      // Только тип: `FormatException` несёт кусок строки — имя должника.
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Кэш списка дел не прочитан',
      );

      return null;
    }
  }

  /// Дело удалено (AG-0031): без сети оно не должно вернуться из кэша.
  Future<void> remove(String caseId) async {
    final items = await read();
    if (items == null || !items.any((item) => item.id == caseId)) return;

    await write([
      for (final item in items)
        if (item.id != caseId) item,
    ]);
  }

  Future<void> clear() async {
    try {
      await _storage.deleteValue(CaseStorageKey.casesCache);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Кэш списка дел не стёрт');
    }
  }
}
