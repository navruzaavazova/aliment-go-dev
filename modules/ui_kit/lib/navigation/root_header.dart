import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_layout.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Шапка корневого экрана — «Мои дела» на S2 (design.md §3, «02 Дела»):
/// заголовок `display` слева, справа [trailing] (`IconCircleButton`
/// профиля — с S11), поля [AlgLayout.rootHeaderPadding]. «Назад» нет.
class RootHeader extends StatelessWidget {
  const RootHeader({required this.title, this.trailing, super.key});

  static const double _gap = 12;

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final action = trailing;

    return Padding(
      padding: AlgLayout.rootHeaderPadding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: AlgTypography.display.copyWith(
                    color: context.alg.onSurface,
                  ),
                ),
              ),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(width: _gap),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
