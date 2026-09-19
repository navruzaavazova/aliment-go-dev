import 'package:common_base/bloc.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_colors.dart';
import 'package:debug_service/presentation/screen/widgets/debug_section.dart';
import 'package:flutter/material.dart';

/// Выбор сервера: пресеты dev / prod и произвольный URL.
class ServerSection extends StatelessWidget {
  const ServerSection({required this.state, super.key});

  final DebugState state;

  @override
  Widget build(BuildContext context) {
    final draft = state.draft;

    return DebugSection(
      title: 'СЕРВЕР',
      children: [
        Text(
          'Сейчас: ${state.currentBaseUrl}',
          style: const TextStyle(color: DebugColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        _ServerOption(
          serverKind: ServerKind.dev,
          title: 'dev',
          subtitle: state.presets.dev,
          groupValue: draft.serverKind,
        ),
        _ServerOption(
          serverKind: ServerKind.prod,
          title: 'prod',
          subtitle: state.presets.prod,
          groupValue: draft.serverKind,
        ),
        _ServerOption(
          serverKind: ServerKind.custom,
          title: 'custom',
          subtitle: 'свой адрес',
          groupValue: draft.serverKind,
        ),
        const SizedBox(height: 4),
        DebugTextField(
          initialValue: draft.customBaseUrl,
          hintText: 'https://10.0.2.2:8000',
          enabled: draft.serverKind == ServerKind.custom,
          errorText: state.hasCustomUrlError
              ? 'Адрес должен начинаться с http:// или https://'
              : null,
          onChanged: (url) =>
              context.read<DebugBloc>().add(CustomUrlChangedEvent(url)),
        ),
      ],
    );
  }
}

class _ServerOption extends StatelessWidget {
  const _ServerOption({
    required this.serverKind,
    required this.title,
    required this.subtitle,
    required this.groupValue,
  });

  final ServerKind serverKind;
  final String title;
  final String subtitle;
  final ServerKind? groupValue;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () =>
        context.read<DebugBloc>().add(ServerKindSelectedEvent(serverKind)),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            groupValue == serverKind
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: groupValue == serverKind
                ? DebugColors.accent
                : DebugColors.textMuted,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: DebugColors.text, fontSize: 14),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: DebugColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
