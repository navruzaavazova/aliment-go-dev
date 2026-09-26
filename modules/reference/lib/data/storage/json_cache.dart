import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Кэш справочника — ответ сервера одной JSON-строкой в `LocalStorage`:
/// ПДн в справочниках нет. Рядом с ответом — когда он получен: по этому
/// времени репозиторий решает, не протух ли кэш (D54).
///
/// Кэш — удобство: битый читается как «кэша нет» и стирается, сбой записи
/// уходит в лог, а не наверх. Общий для банка вопросов и каталога.
abstract class JsonCache<T> {
  const JsonCache({required this._localStorage, required this._logger});

  static const _fetchedAtKey = 'fetched_at';
  static const _valueKey = 'value';

  final LocalStorage _localStorage;
  final Logger _logger;

  StorageKey get key;

  /// Что лежит в кэше — в родительном падеже, для лога: «Кэш {name} не записан».
  String get name;

  T decode(Map<String, dynamic> json);

  Map<String, dynamic> encode(T value);

  /// Закэшированное значение; нет или битое — `null`.
  ///
  /// Кэш из AG-0014 лежит без конверта — читается как есть и без времени
  /// получения, то есть сразу протухшим.
  Future<CacheEntry<T>?> read() async {
    final raw = _localStorage.getString(key);
    if (raw == null) return null;

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (!json.containsKey(_valueKey)) return CacheEntry(decode(json));

      final fetchedAt = json[_fetchedAtKey];

      return CacheEntry(
        decode(json[_valueKey] as Map<String, dynamic>),
        fetchedAt: fetchedAt is String ? DateTime.tryParse(fetchedAt) : null,
      );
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

  Future<void> write(T value, {required DateTime fetchedAt}) async {
    try {
      await _localStorage.setString(
        key,
        jsonEncode({
          _fetchedAtKey: fetchedAt.toUtc().toIso8601String(),
          _valueKey: encode(value),
        }),
      );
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

/// Значение из кэша и когда оно получено с сервера.
class CacheEntry<T> extends Equatable {
  const CacheEntry(this.value, {this.fetchedAt});

  /// Сколько живёт кэш справочника, пока его не сверяют с `/meta` (D54).
  static const Duration ttl = Duration(hours: 24);

  final T value;

  /// `null` — кэш из прошлой версии приложения, без времени.
  final DateTime? fetchedAt;

  /// Кэш моложе [ttl] на момент [now].
  bool isFreshAt(DateTime now) {
    final fetched = fetchedAt;

    return fetched != null && now.difference(fetched) < ttl;
  }

  @override
  List<Object?> get props => [value, fetchedAt];
}
