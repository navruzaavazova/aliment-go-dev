import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/lawyer_button.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон плашки шага.
enum StepNoteTone {
  /// «Нужна помощь юриста» — жёлтый тинт с контуром (макет AG-0035, П7).
  /// Плотный жёлтый остаётся только у срока ответа (`WaitBadge`).
  lawyer,

  /// Справка шага: госпошлина, срок давности — нейтральная подложка.
  neutral,
}

/// Плашка внутри `StepCard` (D74): иконка 20, необязательный заголовок
/// и текст `caption`. У плашки юриста под текстом — `LawyerButton`
/// «Обратиться к юристу» (SPEC AG-0047 §5, вместо ссылки «Как найти
/// юриста»); нейтральная — без действия.
///
/// Не `InfoBanner`: у плашки шага есть заголовок и кнопка под текстом,
/// а баннер — одна строка с действием справа.
class StepNote extends StatelessWidget {
  const StepNote({
    required this.icon,
    required this.text,
    this.title,
    this.tone = StepNoteTone.neutral,
    this.lawyerLabel,
    this.onLawyer,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 11,
  );
  static const double _radius = 14;
  static const double _iconSize = 20;
  static const double _gap = 10;
  static const double _titleGap = 2;
  static const double _buttonGap = 10;

  final IconData icon;

  /// Заголовок `rowTitle` — «Нужна помощь юриста»; `null` — только текст.
  final String? title;
  final String text;
  final StepNoteTone tone;

  /// «Обратиться к юристу» — `LawyerButton` под текстом; только у плашки
  /// юриста, без [onLawyer] не рисуется.
  final String? lawyerLabel;
  final VoidCallback? onLawyer;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final palette = _paletteOf(colors, tone);
    final heading = title;
    final lawyer = lawyerLabel;
    final onLawyerTap = onLawyer;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: palette.border),
      ),
      child: Padding(
        padding: _padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(
              child: Icon(icon, size: _iconSize, color: palette.icon),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (heading != null) ...<Widget>[
                    Text(
                      heading,
                      style: AlgTypography.rowTitle.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: _titleGap),
                  ],
                  Text(
                    text,
                    style: AlgTypography.caption.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (tone == StepNoteTone.lawyer &&
                      lawyer != null &&
                      onLawyerTap != null) ...<Widget>[
                    const SizedBox(height: _buttonGap),
                    LawyerButton(label: lawyer, onTap: onLawyerTap),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static ({Color background, Color border, Color icon}) _paletteOf(
    AlgColors colors,
    StepNoteTone tone,
  ) => switch (tone) {
    StepNoteTone.lawyer => (
      background: colors.tintOf(colors.tertiary),
      border: colors.borderOf(colors.tertiary),
      icon: colors.onSurface,
    ),
    StepNoteTone.neutral => (
      background: colors.neutralTintFill,
      border: colors.outlineVariant,
      icon: colors.onSurfaceMuted,
    ),
  };
}
