import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Срок самого взыскателя: «Подать до 14 ноября» (D74, макет AG-0035, П5).
///
/// Пара к `WaitBadge`: тот — ждём вторую сторону, жёлтым; этот — подать
/// должен человек, тоном «нужно действие» — тинт и контур `primary`, не
/// ошибка (Д-143). Подпись — в sentence case, капс поднимает бейдж;
/// скринридер читает исходную подпись.
class SubmitBadge extends StatelessWidget {
  const SubmitBadge({required this.label, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 11,
    vertical: 5,
  );
  static const double _iconSize = 14;
  static const double _iconGap = 6;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.tintOf(colors.primary),
          borderRadius: BorderRadius.circular(AlgShapes.radiusBadge),
          border: Border.all(color: colors.borderOf(colors.primary)),
        ),
        child: Padding(
          padding: _padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                AlgIcons.editCalendar,
                size: _iconSize,
                color: colors.accentText,
              ),
              const SizedBox(width: _iconGap),
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  style: AlgTypography.caps.copyWith(color: colors.accentText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
