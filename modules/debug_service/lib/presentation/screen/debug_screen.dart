import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:debug_service/di/debug_screen_di_module.dart';
import 'package:debug_service/domain/services/http_inspector.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_menu_entry.dart';
import 'package:debug_service/presentation/screen/debug_view.dart';
import 'package:flutter/material.dart';
import 'package:talker/talker.dart';

/// Точка входа на дебаг-экран: держит скоуп и раздаёт зависимости во view.
class DebugScreen extends StatelessWidget {
  const DebugScreen({
    this.module = const DebugScreenDiModule(),
    this.entries = const <DebugMenuEntry>[],
    super.key,
  });

  final DebugScreenDiModule module;

  /// Пункты меню от приложения — см. [DebugMenuEntry].
  final List<DebugMenuEntry> entries;

  @override
  Widget build(BuildContext context) => DiScopeWidget<DebugScreenDiModule>(
    module: module,
    builder: (context, module) => BlocProvider<DebugBloc>(
      create: (_) => module.get<DebugBloc>(),
      child: DebugView(
        talker: module.get<Talker>(),
        httpInspector: module.get<HttpInspector>(),
        entries: entries,
      ),
    ),
  );
}
