# network

Чистый Dart-пакет: `Dio` через `createDio(NetworkConfig)`, `RestClientService`,
`DataParser`'ы, `NetworkErrorHandler` (маппинг `DioException` → `AppFailure`),
`ServerError` в формате FastAPI (`detail`).

Зависит только от `core_contracts` и `dio`. Не знает про Flutter, авторизацию и домен.
