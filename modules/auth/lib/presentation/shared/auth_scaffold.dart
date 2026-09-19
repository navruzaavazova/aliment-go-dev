import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Каркас экранов S1.x (design.md §3): шапка не скроллится, содержимое —
/// одной колонкой в скролле, липкая панель — последним элементом `Column`,
/// чтобы ехать над клавиатурой.
///
/// Без панели (S1.1: обе кнопки в потоке) низ скролла сам отступает
/// от системной зоны.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.header,
    required this.children,
    this.bottomBar,
    this.gap = AlgLayout.screenGap,
    super.key,
  });

  final Widget header;
  final List<Widget> children;
  final Widget? bottomBar;

  /// Промежуток между блоками скролла.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final bar = bottomBar;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SafeArea(bottom: false, child: header),
          Expanded(
            child: SingleChildScrollView(
              padding: AlgLayout.scrollPadding.copyWith(
                bottom: bar == null ? gap + context.padding.bottom : gap,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children.divider(SizedBox(height: gap)),
              ),
            ),
          ),
          ?bar,
        ],
      ),
    );
  }
}
