import 'package:network/src/extended_error.dart';

/// Разбор `response.data` в модель. Любая ошибка разбора → [ParseError].
abstract interface class DataParser<T> {
  T parse(Object? data);
}

/// JSON-объект → [T].
class ObjectParser<T> implements DataParser<T> {
  const ObjectParser(this._converter);

  final T Function(Map<String, dynamic> json) _converter;

  @override
  T parse(Object? data) => _guard(() => _converter(_asJsonObject(data)));
}

/// JSON-массив объектов → `List<T>`. С [forKey] — массив берётся из поля объекта.
class ListParser<T> implements DataParser<List<T>> {
  const ListParser(this._converter, {this.forKey});

  final T Function(Map<String, dynamic> json) _converter;
  final String? forKey;

  @override
  List<T> parse(Object? data) => _guard(() {
    final key = forKey;
    final raw = key == null ? data : _asJsonObject(data)[key];
    if (raw is! List<dynamic>) {
      throw FormatException('Expected JSON array, got ${raw.runtimeType}');
    }

    return raw.map((item) => _converter(_asJsonObject(item))).toList();
  });
}

/// Сырая строка ответа → [T].
class RawParser<T> implements DataParser<T> {
  const RawParser(this._converter);

  final T Function(String data) _converter;

  @override
  T parse(Object? data) => _guard(() {
    if (data is! String) {
      throw FormatException('Expected String, got ${data.runtimeType}');
    }

    return _converter(data);
  });
}

Map<String, dynamic> _asJsonObject(Object? data) {
  if (data is Map<String, dynamic>) return data;

  throw FormatException('Expected JSON object, got ${data.runtimeType}');
}

T _guard<T>(T Function() parse) {
  try {
    return parse();
  } catch (e, stackTrace) {
    throw ParseError(e, stackTrace);
  }
}
