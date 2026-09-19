import 'package:equatable/equatable.dart';

/// Тело ошибки FastAPI — три штатные формы поля `detail`:
/// - строка `{"detail": "..."}` (`HTTPException(detail=str)`);
/// - список `{"detail": [{"loc": [...], "msg": "...", "type": "..."}]}` (422);
/// - объект `{"detail": {"code": "...", "message": "...", ...}}`
///   (`HTTPException(detail=dict)`) — типизированные ошибки фич.
///
/// Объектная форма разбирается без знания о конкретной фиче: [code] и
/// [message] — общие поля, всё остальное лежит в [details], и уже фича
/// (репозиторий) переводит `ServerError` в свою доменную ошибку.
///
/// Парсер защитный: неизвестный формат даёт `null` из [tryParse],
/// а не исключение.
class ServerError extends Equatable {
  const ServerError({
    required this.message,
    this.code,
    this.details = const {},
    this.validationErrors = const [],
  });

  /// `detail`-строка, `message` объекта либо `msg` первой ошибки валидации.
  final String message;

  /// Машинный код ошибки из объектного `detail` (`otp_invalid`, …).
  /// У строковой и списочной форм его нет.
  final String? code;

  /// Объектный `detail` целиком — поля сверх [code] и [message]
  /// (`attempts_left`, `retry_after_sec`, …) читает фича.
  final Map<String, dynamic> details;

  final List<ValidationError> validationErrors;

  static const _detailKey = 'detail';
  static const _codeKey = 'code';
  static const _messageKey = 'message';

  static ServerError? tryParse(Object? data) {
    if (data is! Map<String, dynamic>) return null;

    final detail = data[_detailKey];
    if (detail is String) return ServerError(message: detail);

    if (detail is List<dynamic>) return _fromValidationErrors(detail);

    if (detail is Map<String, dynamic>) return _fromObject(detail);

    return null;
  }

  static ServerError? _fromValidationErrors(List<dynamic> detail) {
    final errors = detail
        .whereType<Map<String, dynamic>>()
        .map(ValidationError.fromJson)
        .toList();
    if (errors.isEmpty) return null;

    return ServerError(message: errors.first.msg, validationErrors: errors);
  }

  /// Пустой объект не несёт ничего, на что можно среагировать, — как и
  /// пустой список: `null`, дальше это `NetworkInfraFailure`.
  static ServerError? _fromObject(Map<String, dynamic> detail) {
    if (detail.isEmpty) return null;

    final code = detail[_codeKey];
    final message = detail[_messageKey];

    return ServerError(
      message: message is String ? message : '',
      code: code is String ? code : null,
      details: Map<String, dynamic>.unmodifiable(detail),
    );
  }

  @override
  List<Object?> get props => [message, code, details, validationErrors];
}

class ValidationError extends Equatable {
  const ValidationError({
    required this.loc,
    required this.msg,
    required this.type,
  });

  factory ValidationError.fromJson(Map<String, dynamic> json) {
    final loc = json['loc'];

    return ValidationError(
      loc: loc is List<dynamic> ? loc.map((e) => '$e').toList() : const [],
      msg: '${json['msg'] ?? ''}',
      type: '${json['type'] ?? ''}',
    );
  }

  /// Путь до поля: `["body", "name"]`.
  final List<String> loc;
  final String msg;
  final String type;

  @override
  List<Object?> get props => [loc, msg, type];
}
