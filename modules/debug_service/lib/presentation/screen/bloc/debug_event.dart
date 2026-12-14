part of 'debug_bloc.dart';

sealed class DebugEvent extends Equatable {
  const DebugEvent();

  @override
  List<Object?> get props => [];
}

final class ServerKindSelectedEvent extends DebugEvent {
  const ServerKindSelectedEvent(this.serverKind);

  final ServerKind serverKind;

  @override
  List<Object?> get props => [serverKind];
}

final class CustomUrlChangedEvent extends DebugEvent {
  const CustomUrlChangedEvent(this.url);

  final String url;

  @override
  List<Object?> get props => [url];
}

final class ProxyToggledEvent extends DebugEvent {
  const ProxyToggledEvent({required this.isEnabled});

  final bool isEnabled;

  @override
  List<Object?> get props => [isEnabled];
}

final class ProxyAddressChangedEvent extends DebugEvent {
  const ProxyAddressChangedEvent(this.address);

  final String address;

  @override
  List<Object?> get props => [address];
}

/// Встроенные моки фич: включены — данные из фикстур, выключены — с сервера.
final class MocksToggledEvent extends DebugEvent {
  const MocksToggledEvent({required this.isEnabled});

  final bool isEnabled;

  @override
  List<Object?> get props => [isEnabled];
}

/// Демо-дела спецблоков в «Мои дела» на Mockoon: показать или скрыть (AG-0059).
final class DemoCasesToggledEvent extends DebugEvent {
  const DemoCasesToggledEvent({required this.isShown});

  final bool isShown;

  @override
  List<Object?> get props => [isShown];
}

/// Открыть инструкцию по установке сертификата Charles.
final class CharlesCertPressedEvent extends DebugEvent {
  const CharlesCertPressedEvent();
}

/// Сохранить черновик и перезапустить приложение.
final class ApplyPressedEvent extends DebugEvent {
  const ApplyPressedEvent();
}
