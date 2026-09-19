# core_contracts

Чистый Dart-пакет без Flutter: `Result`, иерархия `AppFailure`, `UseCase`,
json-конвертеры, чистые extensions, `Logger`.

Нижний уровень зависимостей: на него опираются `network` и `common_base`, сам он ни от кого
из workspace не зависит. Сюда не попадает ничего, что знает про Flutter, сеть или домен.
