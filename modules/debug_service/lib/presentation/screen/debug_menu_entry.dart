import 'package:flutter/material.dart';

/// Пункт дебаг-меню, который приносит приложение: галерея кита, будущие
/// инструменты фич.
///
/// Именно данные, а не готовый виджет: рисует пункт сам дебаг-экран своим
/// стилем, а приложению не приходится знать про его вёрстку — и собирать
/// Material-виджеты в обход правила кита.
class DebugMenuEntry {
  const DebugMenuEntry({
    required this.title,
    required this.icon,
    required this.builder,
  });

  final String title;
  final IconData icon;

  /// Экран, который откроется по нажатию.
  final WidgetBuilder builder;
}
