import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/domain/services/app_restarter.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:equatable/equatable.dart';

part 'debug_event.dart';
part 'debug_state.dart';

/// Блок дебаг-экрана: правки копятся в черновике, применяются одной кнопкой
/// «Применить и перезапустить» — сохранение и рестарт неразделимы.
class DebugBloc extends BaseBloc<DebugEvent, DebugState> {
  DebugBloc({
    required DebugConfigStorage storage,
    required this._restarter,
    required ServerPresets presets,
    required Flavor flavor,
    required this._urlLauncher,
  }) : _storage = storage,
       super(_initialState(storage, presets, flavor)) {
    on<DebugEvent>(_onEvent);
  }

  /// Инструкция Charles по установке корневого сертификата на устройство.
  static const String charlesCertUrl = 'http://www.charlesproxy.com/getssl';

  final DebugConfigStorage _storage;
  final AppRestarter _restarter;
  final AppUrlLauncher _urlLauncher;

  static DebugState _initialState(
    DebugConfigStorage storage,
    ServerPresets presets,
    Flavor flavor,
  ) {
    final saved = storage.read();

    return DebugState(
      saved: saved,
      draft: saved,
      presets: presets,
      flavor: flavor,
    );
  }

  Future<void> _onEvent(DebugEvent event, Emitter<DebugState> emit) =>
      switch (event) {
        ServerKindSelectedEvent() => _onServerKindSelected(event, emit),
        CustomUrlChangedEvent() => _onCustomUrlChanged(event, emit),
        ProxyToggledEvent() => _onProxyToggled(event, emit),
        ProxyAddressChangedEvent() => _onProxyAddressChanged(event, emit),
        MocksToggledEvent() => _onMocksToggled(event, emit),
        DemoCasesToggledEvent() => _onDemoCasesToggled(event, emit),
        CharlesCertPressedEvent() => _onCharlesCertPressed(),
        ApplyPressedEvent() => _onApplyPressed(emit),
      };

  Future<void> _onServerKindSelected(
    ServerKindSelectedEvent event,
    Emitter<DebugState> emit,
  ) async => emit(
    state.copyWith(draft: state.draft.copyWith(serverKind: event.serverKind)),
  );

  /// `trim`: пробел в конце адреса приходит из автоподстановки клавиатуры,
  /// а выглядит как «URL правильный, но кнопка почему-то неактивна».
  Future<void> _onCustomUrlChanged(
    CustomUrlChangedEvent event,
    Emitter<DebugState> emit,
  ) async => emit(
    state.copyWith(
      draft: state.draft.copyWith(customBaseUrl: event.url.trim()),
    ),
  );

  Future<void> _onProxyToggled(
    ProxyToggledEvent event,
    Emitter<DebugState> emit,
  ) async => emit(
    state.copyWith(
      draft: state.draft.copyWith(isProxyEnabled: event.isEnabled),
    ),
  );

  Future<void> _onProxyAddressChanged(
    ProxyAddressChangedEvent event,
    Emitter<DebugState> emit,
  ) async => emit(
    state.copyWith(
      draft: state.draft.copyWith(proxyAddress: event.address.trim()),
    ),
  );

  Future<void> _onMocksToggled(
    MocksToggledEvent event,
    Emitter<DebugState> emit,
  ) async => emit(
    state.copyWith(draft: state.draft.copyWith(useMocks: event.isEnabled)),
  );

  Future<void> _onDemoCasesToggled(
    DemoCasesToggledEvent event,
    Emitter<DebugState> emit,
  ) async => emit(
    state.copyWith(draft: state.draft.copyWith(showDemoCases: event.isShown)),
  );

  Future<void> _onCharlesCertPressed() => _urlLauncher.open(charlesCertUrl);

  Future<void> _onApplyPressed(Emitter<DebugState> emit) async {
    if (!state.canApply) return;

    final draft = state.draft;
    // Сервер тот же — прокси, моки, демо-дела: сессию не трогаем, заново
    // входить незачем. Сравнивается то, с чем приложение реально работает.
    final isSameServer =
        draft.effectiveBaseUrl(state.presets, state.flavor) ==
        state.currentBaseUrl;
    // Спиннер — до первого await: у обработчиков конкурентный transformer,
    // и второй тап по «Применить» успел бы пройти `canApply`, пока идёт save.
    emit(state.copyWith(saved: draft, isRestarting: true));
    await _storage.save(draft);

    // Рестарт не ждём: он выбросит дерево вместе с этим блоком,
    // эмитить после него уже некуда.
    unawaited(_restarter.restart(keepSession: isSameServer));
  }
}
