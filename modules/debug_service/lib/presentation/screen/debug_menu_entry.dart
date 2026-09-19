import 'package:flutter/material.dart';

/// Пункт дебаг-меню, который приносит приложение: галерея кита, сброс
/// сессии, будущие инструменты фич.
///
/// Именно данные, а не готовый виджет: рисует пункт сам дебаг-экран своим
/// стилем, а приложению не приходится знать про его вёрстку — и собирать
/// Material-виджеты в обход правила кита.
///
/// Вида два: [DebugMenuEntry.screen] открывает экран, [DebugMenuEntry.action]
/// выполняет действие на месте.
sealed class DebugMenuEntry {
  const DebugMenuEntry({required this.title, required this.icon});

  /// Пункт-экран: по нажатию открывается [DebugScreenEntry.builder].
  const factory DebugMenuEntry.screen({
    required String title,
    required IconData icon,
    required WidgetBuilder builder,
  }) = DebugScreenEntry;

  /// Пункт-действие: по нажатию выполняется [DebugActionEntry.onTap] —
  /// «Сбросить сессию». Экрана нет, меню остаётся на месте, если действие
  /// само его не закрыло (рестарт приложения).
  const factory DebugMenuEntry.action({
    required String title,
    required IconData icon,
    required Future<void> Function() onTap,
  }) = DebugActionEntry;

  final String title;
  final IconData icon;
}

/// Пункт, который открывает свой экран.
final class DebugScreenEntry extends DebugMenuEntry {
  const DebugScreenEntry({
    required super.title,
    required super.icon,
    required this.builder,
  });

  /// Экран, который откроется по нажатию.
  final WidgetBuilder builder;
}

/// Пункт-действие.
final class DebugActionEntry extends DebugMenuEntry {
  const DebugActionEntry({
    required super.title,
    required super.icon,
    required this.onTap,
  });

  final Future<void> Function() onTap;
}
