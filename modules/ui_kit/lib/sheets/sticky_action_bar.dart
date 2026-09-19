import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/button_pair.dart';
import 'package:ui_kit/theme/alg_layout.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Липкая панель внизу экрана — слой L3 (SPEC §3, §5): `containerLow` 94 %,
/// грань сверху, размытие скролла под ней.
///
/// Здесь живёт главное действие экрана — одно, `primaryGlow lg54` (SPEC §7,
/// правило 4). Рядом с ним [companion] — только сопровождение, а не
/// альтернатива: «Поделиться» + «Скачать .docx»; не помещаются рядом —
/// встают столбиком, главное сверху. Под кнопкой — [caption]
/// по центру: «Имена и адреса в модель не уходят».
///
/// Низ — системный `viewPadding.bottom` плюс собственный отступ панели
/// ([AlgLayout.stickyBarPadding]): 42 из макета — это рамка iPhone,
/// а не токен.
class StickyActionBar extends StatelessWidget {
  const StickyActionBar({
    required this.action,
    this.companion,
    this.caption,
    super.key,
  });

  /// Плотность панели: 94 % из кита.
  static const double _surfaceAlpha = 0.94;

  static const double _gap = 10;
  static const double _captionGap = 8;

  /// Главное действие экрана.
  final AppButton action;

  /// Сопровождающее действие слева от главного, той же ширины.
  final AppButton? companion;

  /// Подсказка под кнопкой.
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final second = companion;
    final hint = caption;
    const padding = AlgLayout.stickyBarPadding;

    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow.withValues(alpha: _surfaceAlpha),
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        // Именно `viewPadding`: при открытой клавиатуре `padding` обнуляется,
        // и панель подпрыгнула бы на высоту жестовой полосы.
        padding: padding.copyWith(
          bottom: padding.bottom + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (second == null)
              action
            else
              ButtonPair(
                start: second,
                end: action,
                isEndOnTop: true,
                gap: _gap,
              ),
            if (hint != null) ...<Widget>[
              const SizedBox(height: _captionGap),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: AlgTypography.caption.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // Размытие снаружи поверхности: `BackdropFilter` размывает то, что под
    // ним, поэтому клип обязателен — иначе он тянет весь экран.
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AlgShapes.blur,
          sigmaY: AlgShapes.blur,
        ),
        child: surface,
      ),
    );
  }
}
