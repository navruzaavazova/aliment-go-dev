import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Ссылка строкой с условием второй строкой (SPEC AG-0047 §7, §10):
/// «Калькулятор индексации» · «если алименты в ТДС».
///
/// Есть условие хотя бы у одной ссылки шага — все ссылки шага строками,
/// столбиком; нет — `SiteButton` в строку. Это решает экран. Адрес знает
/// экран, строка — только подписи, иконку и нажатие. Высота не меньше 56.
class SiteRow extends StatelessWidget {
  const SiteRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.condition,
    super.key,
  });

  static const double _minHeight = 56;
  static const double _radius = 14;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  );
  static const double _iconSize = 20;
  static const double _trailingSize = 18;
  static const double _gap = 12;
  static const double _lineGap = 2;

  /// Иконка ссылки — `calculate`, `table_chart`…
  final IconData icon;
  final String title;

  /// Условие — «если алименты в ТДС»; `null` — строка без второй строки.
  final String? condition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final subtitle = condition;

    return Semantics(
      button: true,
      link: true,
      label: subtitle == null ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.containerLow,
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(color: colors.outline),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: _minHeight,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: _padding,
              child: Row(
                children: <Widget>[
                  Icon(icon, size: _iconSize, color: colors.accentText),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          style: AlgTypography.rowTitle.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        if (subtitle != null) ...<Widget>[
                          const SizedBox(height: _lineGap),
                          Text(
                            subtitle,
                            style: AlgTypography.caption.copyWith(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Icon(
                    AlgIcons.openInNew,
                    size: _trailingSize,
                    color: colors.accentText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
