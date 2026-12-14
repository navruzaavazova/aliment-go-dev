import 'package:common_base/bloc.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_colors.dart';
import 'package:debug_service/presentation/screen/widgets/debug_section.dart';
import 'package:flutter/material.dart';

/// Откуда фичи берут данные: встроенные моки или сервер из секции выше,
/// и показывать ли демо-дела спецблоков на Mockoon (AG-0059).
///
/// Показывается только в dev: в prod моков нет, и переключатели были бы
/// декорацией.
class DataSection extends StatelessWidget {
  const DataSection({required this.state, super.key});

  static const Key mocksSwitchKey = Key('debug_data_mocks_switch');
  static const Key demoCasesSwitchKey = Key('debug_data_demo_cases_switch');

  final DebugState state;

  @override
  Widget build(BuildContext context) {
    final useMocks = state.draft.useMocks;
    final showDemoCases = state.draft.showDemoCases;

    return DebugSection(
      title: 'ДАННЫЕ',
      children: [
        _SwitchRow(
          switchKey: mocksSwitchKey,
          title: 'Встроенные моки',
          value: useMocks,
          onChanged: (isEnabled) => context.read<DebugBloc>().add(
            MocksToggledEvent(isEnabled: isEnabled),
          ),
        ),
        _Hint(
          useMocks
              ? 'Фичи берут данные из фикстур, сервер не нужен'
              : 'Фичи ходят на сервер выше — например, в Mockoon',
        ),
        const SizedBox(height: 12),
        _SwitchRow(
          switchKey: demoCasesSwitchKey,
          title: 'Демо-дела спецблоков',
          value: showDemoCases,
          onChanged: (isShown) => context.read<DebugBloc>().add(
            DemoCasesToggledEvent(isShown: isShown),
          ),
        ),
        _Hint(
          showDemoCases
              ? '13 дел blk-* в «Мои дела» на Mockoon видны'
              : '13 дел blk-* в «Мои дела» на Mockoon скрыты — только у вас',
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.switchKey,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final Key switchKey;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(color: DebugColors.text, fontSize: 14),
        ),
      ),
      Switch(
        key: switchKey,
        value: value,
        activeThumbColor: DebugColors.accent,
        onChanged: onChanged,
      ),
    ],
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(color: DebugColors.textMuted, fontSize: 12),
  );
}
