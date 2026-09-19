import 'package:uuid/uuid.dart';

/// Генерация идентификаторов (idempotency-key запросов, локальные id фото).
abstract interface class UuidGenerator {
  String v4();
}

class UuidGeneratorImpl implements UuidGenerator {
  const UuidGeneratorImpl();

  static const _uuid = Uuid();

  @override
  String v4() => _uuid.v4();
}
