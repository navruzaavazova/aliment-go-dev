import 'package:core_contracts/core_contracts.dart';

/// `422 validation_error` с путями полей (D61): значение не прошло
/// смысловую проверку бэкенда. [fieldMessages] — текст ошибки у поля
/// `{путь: текст}`, для части [fields] его может не быть.
class FieldValidationFailure extends AppFailure {
  FieldValidationFailure({
    required List<String> fields,
    required Map<String, String> fieldMessages,
    super.message = 'Validation failed',
  }) : fields = List.unmodifiable(fields),
       fieldMessages = Map.unmodifiable(fieldMessages);

  final List<String> fields;
  final Map<String, String> fieldMessages;

  @override
  List<Object?> get props => [message, fields, fieldMessages];
}
