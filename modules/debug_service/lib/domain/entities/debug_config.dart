import 'package:common_base/utils.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:equatable/equatable.dart';

/// Выбор сервера в дебаг-меню.
enum ServerKind { dev, prod, custom }

/// Настройки дебага, переживающие перезапуск приложения.
class DebugConfig extends Equatable {
  const DebugConfig({
    this.serverKind,
    this.customBaseUrl = '',
    this.isProxyEnabled = false,
    this.proxyAddress = defaultProxyAddress,
    this.useMocks = true,
  });

  /// Дефолт Charles.
  static const String defaultProxyAddress = '127.0.0.1:8888';

  static final RegExp _customUrlPattern = RegExp(r'^https?://\S+$');

  /// Хост — IP или имя (`localhost`, `macbook.local`): Charles на маке
  /// в одной сети с устройством адресуется именно так.
  static final RegExp _proxyAddressPattern = RegExp(r'^[A-Za-z0-9._-]+:\d+$');

  /// `null` — сервер не выбирали, берём пресет флейвора.
  final ServerKind? serverKind;
  final String customBaseUrl;
  final bool isProxyEnabled;
  final String proxyAddress;

  /// Фичи берут данные из встроенных моков, а не с сервера. По умолчанию
  /// включено: dev-сборка работает без бэкенда, пока его нет.
  final bool useMocks;

  bool get isValidCustomUrl => _customUrlPattern.hasMatch(customBaseUrl);

  bool get isValidProxyAddress => _proxyAddressPattern.hasMatch(proxyAddress);

  /// Конфиг можно применять: заполнено то, что реально используется.
  bool get isValid =>
      (serverKind != ServerKind.custom || isValidCustomUrl) &&
      (!isProxyEnabled || isValidProxyAddress);

  /// Адрес, с которым приложение работает при этом конфиге. Единственное место
  /// резолва: экран и сетевой слой обязаны показывать и использовать одно и то же.
  String effectiveBaseUrl(ServerPresets presets, Flavor flavor) =>
      switch (serverKind) {
        null => presets.baseUrlFor(flavor),
        ServerKind.dev => presets.dev,
        ServerKind.prod => presets.prod,
        ServerKind.custom when isValidCustomUrl => customBaseUrl,
        // Мусор в custom-поле не должен превратиться в неработающую сборку.
        ServerKind.custom => presets.baseUrlFor(flavor),
      };

  /// Сбросить [serverKind] в `null` нельзя — из меню сервер только выбирают.
  DebugConfig copyWith({
    ServerKind? serverKind,
    String? customBaseUrl,
    bool? isProxyEnabled,
    String? proxyAddress,
    bool? useMocks,
  }) => DebugConfig(
    serverKind: serverKind ?? this.serverKind,
    customBaseUrl: customBaseUrl ?? this.customBaseUrl,
    isProxyEnabled: isProxyEnabled ?? this.isProxyEnabled,
    proxyAddress: proxyAddress ?? this.proxyAddress,
    useMocks: useMocks ?? this.useMocks,
  );

  @override
  List<Object?> get props => [
    serverKind,
    customBaseUrl,
    isProxyEnabled,
    proxyAddress,
    useMocks,
  ];
}
