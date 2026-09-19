import 'package:dio/dio.dart';

/// Подставляет в запрос язык интерфейса — `Accept-Language`.
///
/// Локаль приходит поставщиком, а не значением: пакет чистый Dart и про
/// `Localizations` ничего не знает, а язык меняется в рантайме — перехватчик
/// пересоздавать при этом не нужно.
///
/// Пустое значение заголовок не добавляет: пусть сервер отвечает своим
/// значением по умолчанию, чем клиент пришлёт заведомо неверное.
class AcceptLanguageInterceptor extends Interceptor {
  const AcceptLanguageInterceptor({required this.languageCode});

  static const String headerName = 'Accept-Language';

  /// Код языка запроса. У alimentgo один язык — всегда `ru`.
  final String Function() languageCode;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final code = languageCode();

    if (code.isNotEmpty) {
      options.headers[headerName] = code;
    }

    handler.next(options);
  }
}
