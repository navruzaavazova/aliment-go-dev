import 'package:case_data/domain/failures/field_validation_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// `422 validation_error` с объектным `detail` → [FieldValidationFailure]
/// (D61): `detail.fields` — пути, `detail.field_messages` — текст у поля.
/// Остальное (другой статус или код, список FastAPI без кода) — `null`,
/// вызывающий пробрасывает ошибку как есть.
extension FieldValidationMapper on ServerFailure<ServerError> {
  static const _unprocessable = 422;
  static const _validationError = 'validation_error';
  static const _fieldsKey = 'fields';
  static const _fieldMessagesKey = 'field_messages';

  FieldValidationFailure? toFieldValidationFailure() {
    if (statusCode != _unprocessable || model.code != _validationError) {
      return null;
    }

    final details = model.details;
    final fields = details[_fieldsKey];
    final messages = details[_fieldMessagesKey];

    return FieldValidationFailure(
      message: model.message,
      fields: fields is List ? fields.whereType<String>().toList() : const [],
      fieldMessages: messages is Map
          ? {
              for (final MapEntry(:key, :value) in messages.entries)
                if (key is String && value is String) key: value,
            }
          : const {},
    );
  }
}
