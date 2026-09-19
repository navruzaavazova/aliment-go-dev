part of 'debug_bloc.dart';

/// [saved] — что применено сейчас, [draft] — что набрал пользователь.
/// Разница между ними и есть «есть что применять».
class DebugState extends Equatable {
  const DebugState({
    required this.saved,
    required this.draft,
    required this.presets,
    required this.flavor,
    this.isRestarting = false,
  });

  final DebugConfig saved;
  final DebugConfig draft;
  final ServerPresets presets;
  final Flavor flavor;
  final bool isRestarting;

  /// Кнопка «Применить и перезапустить» активна только при реальном
  /// и валидном изменении.
  bool get canApply => !isRestarting && draft.isValid && draft != saved;

  /// Адрес, с которым приложение работает прямо сейчас.
  String get currentBaseUrl => saved.effectiveBaseUrl(presets, flavor);

  /// Ошибку показываем только когда есть что показывать: пустое поле —
  /// это «ещё не ввёл», а не «ввёл неправильно».
  bool get hasCustomUrlError =>
      draft.serverKind == ServerKind.custom &&
      draft.customBaseUrl.isNotEmpty &&
      !draft.isValidCustomUrl;

  bool get hasProxyAddressError =>
      draft.isProxyEnabled &&
      draft.proxyAddress.isNotEmpty &&
      !draft.isValidProxyAddress;

  DebugState copyWith({
    DebugConfig? saved,
    DebugConfig? draft,
    bool? isRestarting,
  }) => DebugState(
    saved: saved ?? this.saved,
    draft: draft ?? this.draft,
    presets: presets,
    flavor: flavor,
    isRestarting: isRestarting ?? this.isRestarting,
  );

  @override
  List<Object?> get props => [saved, draft, presets, flavor, isRestarting];
}
