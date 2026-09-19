import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон баннера. В alimentgo — `info` · `surface` · `error` (SPEC §4).
enum BannerTone {
  /// Нейтральное напоминание.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  neutral,

  /// Правило платформы там, где возник вопрос; устаревший план
  /// (SPEC §7, правило 2).
  info,

  /// Ждём чужого действия — плотный жёлтый.
  ///
  /// Не используется нигде (SPEC §7, правило 3): жёлтый в alimentgo занят
  /// сроком ответа второй стороны (`WaitBadge`).
  warning,

  /// Действие невозможно.
  error,

  /// Строка на поверхности экрана с действием справа: допущение модели
  /// с «Это не так», данные не сохраняются (иконка `lock`).
  ///
  /// Не тонирована смыслом — стоит на поверхности экрана и не спорит
  /// с карточками вокруг.
  surface,
}

/// Плашка-объяснение в потоке экрана: правило платформы, допущение модели,
/// почему поле нужно.
///
/// Не оверлей и не диалог: баннер стоит там, где возник вопрос.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    required this.icon,
    required this.text,
    this.tone = BannerTone.info,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );

  static const double _gap = 10;
  static const double _iconSize = 17;

  // Геометрия строки в потоке списка — только для [BannerTone.surface]:
  // остальные четыре тона нарисованы в ките и не двигаются.
  static const double _surfaceMinHeight = 52;
  static const double _surfaceRadius = 14;
  static const double _surfaceIconSize = 19;

  final IconData icon;
  final String text;
  final BannerTone tone;

  /// Действие в правой части строки: «Это не так» у допущения.
  final String? actionLabel;
  final VoidCallback? onAction;

  bool get _isSurface => tone == BannerTone.surface;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final palette = _paletteOf(colors, tone);
    final borderColor = palette.border;
    final foreground = palette.foreground;
    final action = actionLabel;

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: _isSurface ? _surfaceMinHeight : 0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: BorderRadius.circular(
            _isSurface ? _surfaceRadius : AlgShapes.radiusField,
          ),
          border: borderColor == null ? null : Border.all(color: borderColor),
        ),
        child: Padding(
          padding: _padding,
          child: Row(
            crossAxisAlignment: _isSurface
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                icon,
                size: _isSurface ? _surfaceIconSize : _iconSize,
                color: foreground,
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Text(
                  text,
                  style: _isSurface
                      ? AlgTypography.chipMuted.copyWith(
                          color: foreground,
                          height: 1.4,
                        )
                      : AlgTypography.caption.copyWith(
                          color: foreground,
                          height: 1.5,
                        ),
                ),
              ),
              if (action != null) _Action(label: action, onTap: onAction),
            ],
          ),
        ),
      ),
    );
  }

  static ({Color background, Color foreground, Color? border}) _paletteOf(
    AlgColors colors,
    BannerTone tone,
  ) => switch (tone) {
    BannerTone.surface => (
      background: colors.containerLow,
      foreground: colors.onSurface,
      border: colors.outline,
    ),
    BannerTone.neutral => (
      background: colors.neutralTintFill,
      foreground: colors.onSurfaceMuted,
      border: null,
    ),
    BannerTone.info => (
      background: colors.tintOf(colors.primary),
      foreground: colors.accentText,
      border: colors.borderOf(colors.primary),
    ),
    // Жёлтый плотный, а не тинт: ожидание должно быть заметно сразу.
    BannerTone.warning => (
      background: colors.tertiary,
      foreground: colors.onTertiary,
      border: null,
    ),
    BannerTone.error => (
      background: colors.tintOf(colors.error),
      foreground: colors.error,
      border: colors.borderOf(colors.error),
    ),
  };
}

/// Действие строки: подпись в зоне нажатия не меньше минимальной.
class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AlgTypography.chip.copyWith(color: colors.accentText),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
