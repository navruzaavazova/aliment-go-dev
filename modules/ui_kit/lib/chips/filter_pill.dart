import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Вид чипа. В alimentgo — `filter` и `form` (SPEC §4).
enum ChipVariant {
  /// Чип ситуации на S5: дописывает формулировку, ничего не решает.
  /// Светится при выборе.
  filter,

  /// «Чип формы 48»: короткие «Да / Нет / Не знаю», доли «1/6 · 1/4».
  /// `containerHigh`, при выборе `primary`, без свечения.
  form,

  /// Выбор категории — стеклянная плашка.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  category,

  /// Чип поверх фотографии.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  glass,
}

/// Чип фильтра. Имя из кита: `FilterPill`, а не `FilterChip` — чтобы не
/// путаться с Material.
class FilterPill extends StatelessWidget {
  const FilterPill({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.variant = ChipVariant.filter,
    this.trailingIcon,
    this.removable = false,
    this.onRemove,
    this.maxWidth = _maxWidth,
    super.key,
  }) : assert(
         !removable || variant == ChipVariant.filter,
         'Крестик нарисован только у чипа фильтра',
       );

  /// Высота чипа фильтра из макета. Тач-зона больше — её задаёт ряд
  /// ([AlgShapes.minTouch]), сам чип остаётся визуально 36.
  static const double filterHeight = 36;

  /// Высота чипа формы. У чипа фильтра тач-зону до 48 добирает зона вокруг,
  /// а в форме чипы стоят сеткой с переносом — добирать нечем, поэтому
  /// зоной становится сам чип.
  static const double formHeight = AlgShapes.minTouch;

  /// Вертикального отступа нет: высоту чипа фильтра держит [filterHeight],
  /// а не сумма строки и полей — иначе она уезжает вслед за кеглем.
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 16);

  /// В форме поля шире: чип крупнее, и текст не должен липнуть к краю.
  static const EdgeInsets _formPadding = EdgeInsets.symmetric(horizontal: 18);

  /// С крестиком поле справа уже: отступ отдан зоне нажатия крестика.
  /// Вертикального отступа нет намеренно — высоту чипа задаёт сама зона
  /// крестика (она во всю высоту чипа), иначе чип вырастал бы до 54.
  static const EdgeInsets _removablePadding = EdgeInsets.only(
    left: 16,
    right: 12,
  );

  /// Ширина чипа ограничена: длинное название режется многоточием, иначе
  /// один чип выдавливает из ряда все остальные.
  static const double _maxWidth = 240;

  static const double _removeIconSize = 16;
  static const double _removeGap = 5;

  /// Ширина зоны крестика. Промах мимо него не «не сработал тап», а другое
  /// действие: открылась настройка фильтра вместо его снятия, — поэтому зона
  /// шире иконки настолько, насколько позволяет чип.
  static const double _removeZoneWidth = 44;

  /// У стеклянного чипа поля уже: рядом с ним стоит иконка.
  static const EdgeInsets _glassPadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 9,
  );

  /// Свечение выбранного чипа. В ките оно слабее кнопочного (.35 против .4).
  static const double _glowBlur = 18;
  static const double _glowAlpha = 0.35;

  static const double _iconGap = 4;

  final String label;

  /// Действие чипа. `null` — чип показывает факт, а не предлагает действие:
  /// нажатие не проходит, и скринридер не называет его кнопкой. Вид при этом
  /// не меняется: выключенного состояния чипа в ките не нарисовано.
  final VoidCallback? onTap;
  final bool selected;
  final ChipVariant variant;
  final IconData? trailingIcon;

  /// Чип снимается крестиком.
  ///
  /// В alimentgo не используется (SPEC §4).
  final bool removable;

  /// Снятие фильтра. Без него крестик не нажимается.
  final VoidCallback? onRemove;

  /// Предел ширины до многоточия: счёт ведёт вызывающий, кит ширины экрана
  /// не знает.
  final double maxWidth;

  bool get _isGlass =>
      variant == ChipVariant.category || variant == ChipVariant.glass;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final palette = _paletteOf(colors, variant, selected: selected);
    final borderColor = palette.border;
    final glowColor = palette.glow;
    final foreground = palette.foreground;

    final pill = DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
        border: borderColor == null ? null : Border.all(color: borderColor),
        boxShadow: glowColor == null
            ? null
            : <BoxShadow>[BoxShadow(color: glowColor, blurRadius: _glowBlur)],
      ),
      child: Padding(
        padding: switch (variant) {
          ChipVariant.category || ChipVariant.glass => _glassPadding,
          ChipVariant.form => _formPadding,
          ChipVariant.filter when removable => _removablePadding,
          ChipVariant.filter => _padding,
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                // В форме перенос запрещён явно: чип стоит в `Wrap`, и без
                // этого длинное название уезжает во вторую строку внутри чипа.
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style:
                    (selected || _isGlass
                            ? AlgTypography.chip
                            : AlgTypography.chipMuted)
                        .copyWith(color: foreground),
              ),
            ),
            if (trailingIcon != null) ...<Widget>[
              const SizedBox(width: _iconGap),
              Icon(trailingIcon, size: AlgShapes.iconXs, color: foreground),
            ],
            if (removable) ...<Widget>[
              const SizedBox(width: _removeGap),
              _RemoveButton(color: foreground, onTap: onRemove),
            ],
          ],
        ),
      ),
    );

    final tappable = Semantics(
      button: onTap != null,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: switch (variant) {
          // Стеклянный чип живёт по своей высоте: он стоит в ряду с иконкой.
          ChipVariant.category || ChipVariant.glass => pill,
          // Чип формы сам себе тач-зона: 48 в высоту, добирать нечем.
          ChipVariant.form => ConstrainedBox(
            constraints: const BoxConstraints(minHeight: formHeight),
            child: pill,
          ),
          // Чип фильтра остаётся визуально 36, а нажимается на 48: зона
          // прозрачная и лежит снаружи жеста — иначе она не работает вовсе,
          // как бы ни был устроен ряд.
          ChipVariant.filter => SizedBox(
            height: AlgShapes.minTouch,
            // Множители 1 обязательны: без них `Center` растягивает чип
            // на всю зону, и визуальные 36 превращаются в 48.
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: filterHeight),
                child: pill,
              ),
            ),
          ),
        },
      ),
    );

    if (_isGlass) return tappable;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: tappable,
    );
  }

  static _ChipPalette _paletteOf(
    AlgColors colors,
    ChipVariant variant, {
    required bool selected,
  }) {
    if (variant == ChipVariant.category || variant == ChipVariant.glass) {
      return (
        background: colors.glass,
        foreground: colors.onSurface,
        border: colors.outline,
        glow: null,
      );
    }

    // Чип формы не светится: в анкете их десятки, и свечение каждого
    // выбранного превращает форму в гирлянду.
    final isGlowing = selected && variant == ChipVariant.filter;

    return selected
        ? (
            background: colors.primary,
            foreground: colors.onPrimary,
            border: variant == ChipVariant.form ? colors.primary : null,
            glow: isGlowing
                ? colors.primary.withValues(alpha: _glowAlpha)
                : null,
          )
        : (
            background: colors.containerHigh,
            foreground: colors.onSurfaceVariant,
            border: colors.outlineVariant,
            glow: null,
          );
  }
}

/// Крестик снятия фильтра: своя зона нажатия внутри чипа — тап по нему
/// снимает фильтр, тап мимо открывает его настройку.
class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.color, required this.onTap});

  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: context.locale.kitA11yRemoveFilter,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        // Во всю высоту чипа: вертикально зону добирает общая зона нажатия
        // чипа (48), горизонтально — своя ширина.
        height: FilterPill.filterHeight,
        width: FilterPill._removeZoneWidth,
        child: Center(
          child: Icon(
            AlgIcons.close,
            size: FilterPill._removeIconSize,
            color: color,
          ),
        ),
      ),
    ),
  );
}

typedef _ChipPalette = ({
  Color background,
  Color foreground,
  Color? border,
  Color? glow,
});
