import 'package:alimony_core/alimony_core.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:json_annotation/json_annotation.dart';

/// [FieldValue] ↔ JSON черновика. Это формат нашего локального хранилища,
/// а не контракта: в патч поле переводит `FactsPatchMapper`.
///
/// `null` — [FieldEmpty] (до поля не дошли), `{'state': 'unknown'}` —
/// [FieldUnknown], `{'state': 'filled', 'value': …}` — [FieldFilled].
/// Развёрнутая форма нужна, чтобы «не знаю» не путалось с «не заполнял»
/// после перезапуска — ровно та же разница, что и в фактах (D44).
abstract class FieldValueJson<T extends Object>
    implements JsonConverter<FieldValue<T>, Map<String, dynamic>?> {
  const FieldValueJson();

  static const _stateKey = 'state';
  static const _valueKey = 'value';
  static const _unknown = 'unknown';
  static const _filled = 'filled';

  T? decodeValue(Object? json);

  Object encodeValue(T value);

  @override
  FieldValue<T> fromJson(Map<String, dynamic>? json) {
    if (json == null) return FieldEmpty<T>();
    if (json[_stateKey] == _unknown) return FieldUnknown<T>();

    final value = decodeValue(json[_valueKey]);

    // Битое значение — как будто поля не касались: черновик не должен падать.
    return value == null ? FieldEmpty<T>() : FieldFilled<T>(value);
  }

  @override
  Map<String, dynamic>? toJson(FieldValue<T> object) => switch (object) {
    FieldEmpty<T>() => null,
    FieldUnknown<T>() => const {_stateKey: _unknown},
    FieldFilled<T>(:final value) => {
      _stateKey: _filled,
      _valueKey: encodeValue(value),
    },
  };
}

/// Строковое поле с «Не знаю» — фактический адрес должника, начальник ОСП.
class FieldValueStringJson extends FieldValueJson<String> {
  const FieldValueStringJson();

  @override
  String? decodeValue(Object? json) => json is String ? json : null;

  @override
  Object encodeValue(String value) => value;
}

/// Поле даты с «Не знаю» — дата рождения должника.
class FieldValueDateJson extends FieldValueJson<DateTime> {
  const FieldValueDateJson();

  @override
  DateTime? decodeValue(Object? json) =>
      json is String ? DateTime.tryParse(json) : null;

  @override
  Object encodeValue(DateTime value) => DateOnlyJson.formatDate(value);
}
