import 'package:common_base/bloc.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_colors.dart';
import 'package:debug_service/presentation/screen/widgets/debug_section.dart';
import 'package:flutter/material.dart';

/// Откуда фичи берут данные: встроенные моки или сервер из секции выше.
///
/// Показывается только в dev: в prod моков нет, и переключатель был бы
/// декорацией.
class DataSection extends StatelessWidget {
  const DataSection({required this.state, super.key});

  final DebugState state;

  @override
  Widget build(BuildContext context) {
    final useMocks = state.draft.useMocks;

    return DebugSection(
      title: 'ДАННЫЕ',
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Встроенные моки',
                style: TextStyle(color: DebugColors.text, fontSize: 14),
              ),
            ),
            Switch(
              value: useMocks,
              activeThumbColor: DebugColors.accent,
              onChanged: (isEnabled) => context.read<DebugBloc>().add(
                MocksToggledEvent(isEnabled: isEnabled),
              ),
            ),
          ],
        ),
        Text(
          useMocks
              ? 'Фичи берут данные из фикстур, сервер не нужен'
              : 'Фичи ходят на сервер выше — например, в Mockoon',
          style: const TextStyle(color: DebugColors.textMuted, fontSize: 12),
        ),
      ],
    );
  }
}
