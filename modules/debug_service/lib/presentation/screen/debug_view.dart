import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/domain/services/http_inspector.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_colors.dart';
import 'package:debug_service/presentation/screen/debug_menu_entry.dart';
import 'package:debug_service/presentation/screen/widgets/data_section.dart';
import 'package:debug_service/presentation/screen/widgets/debug_section.dart';
import 'package:debug_service/presentation/screen/widgets/proxy_section.dart';
import 'package:debug_service/presentation/screen/widgets/server_section.dart';
import 'package:flutter/material.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Дебаг-экран. Тексты — хардкод ru: экран не для конечных пользователей,
/// в ARB он не нужен.
///
/// [entries] приносит приложение — инструменты, о которых дебаг-модуль знать
/// не должен (галерея кита и то, что появится дальше).
class DebugView extends StatelessWidget {
  const DebugView({
    required this.talker,
    required this.httpInspector,
    this.entries = const <DebugMenuEntry>[],
    super.key,
  });

  final Talker talker;
  final HttpInspector httpInspector;
  final List<DebugMenuEntry> entries;

  @override
  Widget build(BuildContext context) => Theme(
    data: buildDebugTheme(),
    child: BlocBuilder<DebugBloc, DebugState>(
      builder: (context, state) => Stack(
        children: [
          Scaffold(
            backgroundColor: DebugColors.background,
            appBar: AppBar(
              backgroundColor: DebugColors.surface,
              foregroundColor: DebugColors.text,
              title: const Text('Дебаг'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: Text(
                      state.flavor.name,
                      style: const TextStyle(
                        color: DebugColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [
                DebugSection(
                  title: 'ЛОГИ',
                  children: [
                    _NavigationTile(
                      title: 'Логи приложения',
                      icon: Icons.list_alt,
                      onTap: () => _openTalkerScreen(context),
                    ),
                    _NavigationTile(
                      title: 'HTTP-запросы',
                      icon: Icons.http,
                      onTap: httpInspector.show,
                    ),
                  ],
                ),
                if (entries.isNotEmpty)
                  DebugSection(
                    title: 'ИНСТРУМЕНТЫ',
                    children: [
                      for (final entry in entries)
                        switch (entry) {
                          DebugScreenEntry(:final builder) => _NavigationTile(
                            title: entry.title,
                            icon: entry.icon,
                            onTap: () => Navigator.of(
                              context,
                            ).push(MaterialPageRoute<void>(builder: builder)),
                          ),
                          DebugActionEntry(:final onTap) => _NavigationTile(
                            title: entry.title,
                            icon: entry.icon,
                            hasChevron: false,
                            onTap: () => unawaited(onTap()),
                          ),
                        },
                    ],
                  ),
                ServerSection(state: state),
                if (state.flavor == Flavor.dev) DataSection(state: state),
                ProxySection(state: state),
              ],
            ),
            bottomNavigationBar: SafeArea(
              minimum: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
              child: FilledButton(
                onPressed: state.canApply
                    ? () => context.read<DebugBloc>().add(
                        const ApplyPressedEvent(),
                      )
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: DebugColors.accent,
                  foregroundColor: DebugColors.background,
                  disabledBackgroundColor: DebugColors.border,
                  disabledForegroundColor: DebugColors.textMuted,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Применить и перезапустить'),
              ),
            ),
          ),
          if (state.isRestarting)
            const ColoredBox(
              color: Color(0xCC14161A),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    ),
  );

  void _openTalkerScreen(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TalkerScreen(talker: talker, appBarTitle: 'Логи'),
    ),
  );
}

class _NavigationTile extends StatelessWidget {
  const _NavigationTile({
    required this.title,
    required this.icon,
    required this.onTap,
    this.hasChevron = true,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  /// Шеврон — у пунктов, которые открывают экран; у действий его нет.
  final bool hasChevron;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: DebugColors.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: DebugColors.text, fontSize: 14),
            ),
          ),
          if (hasChevron)
            const Icon(
              Icons.chevron_right,
              color: DebugColors.textMuted,
              size: 20,
            ),
        ],
      ),
    ),
  );
}
