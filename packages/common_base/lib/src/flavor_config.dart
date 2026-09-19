/// Окружение сборки.
enum Flavor { dev, prod }

/// Текущий flavor. Устанавливается один раз при старте приложения, до `initDi`.
abstract final class FlavorConfig {
  static Flavor current = Flavor.dev;

  static bool get isDev => current == Flavor.dev;

  static bool get isProd => current == Flavor.prod;

  /// Флейвор сборки: `--dart-define=FLAVOR=dev|prod` главнее режима сборки.
  /// Без define (или с мусором в нём) — release → [Flavor.prod], иначе dev.
  ///
  /// Отдельная функция от значений, а не чтение `String.fromEnvironment`
  /// внутри: иначе ветки не покрыть тестом.
  static Flavor resolve({
    required String define,
    required bool isReleaseMode,
  }) => switch (define) {
    'dev' => Flavor.dev,
    'prod' => Flavor.prod,
    _ => isReleaseMode ? Flavor.prod : Flavor.dev,
  };
}
