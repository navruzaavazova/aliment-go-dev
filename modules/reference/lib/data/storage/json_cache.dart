import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Кэш справочника — ответ сервера одной JSON-строкой в `LocalStorage`:
/// ПДн в справочниках нет.
///
/// Кэш — удобство: битый читается как «кэша нет» и стирается, сбой записи
/// уходит в лог, а не наверх. Общий для банка вопросов и каталога (D54).
abstract class JsonCache<T> {
  const JsonCache({required this._localStorage, required this._logger});

  final LocalStorage _localStorage;
  final Logger _logger;

  StorageKey get key;

  /// Что лежит в кэше — в родительном падеже, для лога: «Кэш {name} не записан».
  String get name;

  T decode(Map<String, dynamic> json);

  Map<String, dynamic> encode(T value);

  /// Закэшированное значение; нет или битое — `null`.
  Future<T?> read() async {
    final raw = _localStorage.getString(key);
    if (raw == null) return null;

    try {
      return decode(jsonDecode(raw) as Map<String, dynamic>);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Кэш $name не разобран — стираем',
      );
      await _remove();

      return null;
    }
  }

  Future<void> write(T value) async {
    try {
      await _localStorage.setString(key, jsonEncode(encode(value)));
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Кэш $name не записан');
    }
  }

  Future<void> _remove() async {
    try {
      await _localStorage.remove(key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Кэш $name не стёрт');
    }
  }
}
