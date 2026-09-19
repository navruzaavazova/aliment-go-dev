import 'package:flutter/material.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/theme/alg_layout.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Секция «Тема»: все токены кита в текущей теме — цвета, шкала тинтов,
/// типографика и геометрия. Пока экранов нет, это единственное место,
/// где видно, что light и dark согласованы.
class ThemeSection extends StatelessWidget {
  const ThemeSection({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return GallerySection(
      title: 'Тема',
      children: <Widget>[
        const GalleryGroupLabel('Поверхности'),
        _ColorGrid(<(String, Color)>[
          ('background', colors.background),
          ('containerLow', colors.containerLow),
          ('containerHigh', colors.containerHigh),
          ('glass', colors.glass),
          ('hairline', colors.hairline),
        ]),
        const GalleryGroupLabel('Текст'),
        _ColorGrid(<(String, Color)>[
          ('onSurface', colors.onSurface),
          ('onSurfaceVariant', colors.onSurfaceVariant),
          ('onSurfaceMuted', colors.onSurfaceMuted),
          ('onSurfaceDisabled', colors.onSurfaceDisabled),
        ]),
        const GalleryGroupLabel('Границы'),
        _ColorGrid(<(String, Color)>[
          ('outline', colors.outline),
          ('outlineVariant', colors.outlineVariant),
        ]),
        const GalleryGroupLabel('Пилюля'),
        _ColorGrid(<(String, Color)>[('pillBg', colors.pillBg)]),
        const GalleryGroupLabel('Бренд'),
        _ColorGrid(<(String, Color)>[
          ('primary', colors.primary),
          ('onPrimary', colors.onPrimary),
          ('accentText', colors.accentText),
          ('primaryContainer', colors.primaryContainer),
          ('primaryDisabled', colors.primaryDisabled),
          ('onPrimaryDisabled', colors.onPrimaryDisabled),
          ('primaryFillTrack', colors.primaryFillTrack),
          ('primaryFillBar', colors.primaryFillBar),
          ('primaryFillGlow', colors.primaryFillGlow),
        ]),
        const GalleryGroupLabel('Семантика'),
        _ColorGrid(<(String, Color)>[
          ('success', colors.success),
          ('onSuccess', colors.onSuccess),
          ('tertiary', colors.tertiary),
          ('onTertiary', colors.onTertiary),
          ('error', colors.error),
        ]),
        const GalleryGroupLabel('Служебные'),
        _ColorGrid(<(String, Color)>[
          ('sheetHandle', colors.sheetHandle),
          ('fieldDisabled', colors.fieldDisabled),
          ('shimmerBase', colors.shimmerBase),
          ('shimmerHi', colors.shimmerHi),
          ('scrim', colors.scrim),
          ('shadow', colors.shadow),
          ('sheetShadow', colors.sheetShadow),
        ]),
        const GalleryGroupLabel('Шкала прозрачности'),
        const _TintScale(),
        const GalleryGroupLabel('Типографика'),
        const _TypographyList(),
        const GalleryGroupLabel('Геометрия'),
        const _ShapesList(),
        const GalleryGroupLabel('Каркас'),
        const _LayoutList(),
      ],
    );
  }
}

class _ColorGrid extends StatelessWidget {
  const _ColorGrid(this.tokens);

  final List<(String, Color)> tokens;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Wrap(
      spacing: AlgShapes.gridGap,
      runSpacing: AlgShapes.gridGap,
      children: <Widget>[
        for (final (String name, Color color) in tokens)
          GalleryColorTile(name: name, color: color),
      ],
    ),
  );
}

/// Три ступени тинта на цветных ролях и на нейтральной: ровно то, чем кит
/// заменил случайные значения прозрачности.
class _TintScale extends StatelessWidget {
  const _TintScale();

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: <Widget>[
          _TintRow(name: 'primary', color: colors.primary),
          _TintRow(name: 'success', color: colors.success),
          _TintRow(name: 'error', color: colors.error),
          _TintRow(name: 'tertiary', color: colors.tertiary),
          _TintRow(
            name: 'neutral',
            color: colors.neutral,
            alphas: <double>[
              colors.neutralTint,
              colors.neutralTintHi,
              colors.neutralBorder,
            ],
          ),
        ],
      ),
    );
  }
}

class _TintRow extends StatelessWidget {
  const _TintRow({required this.name, required this.color, this.alphas});

  final String name;
  final Color color;
  final List<double>? alphas;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final steps =
        alphas ?? <double>[colors.tint, colors.tintHi, colors.tintBorder];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 78,
            child: Text(
              name,
              style: AlgTypography.hint.copyWith(color: colors.onSurface),
            ),
          ),
          for (final double alpha in steps)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                width: 64,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: alpha),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  alpha.toString(),
                  style: AlgTypography.caption.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypographyList extends StatelessWidget {
  const _TypographyList();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (final (String name, TextStyle style, String sample) in _styles)
        _TypographyRow(name: name, style: style, sample: sample),
    ],
  );

  static const List<(String, TextStyle, String)> _styles =
      <(String, TextStyle, String)>[
        ('display', AlgTypography.display, 'Дел пока нет'),
        ('h1', AlgTypography.h1, 'Заявление о розыске'),
        ('h2', AlgTypography.h2, 'Иванов П. А.'),
        ('metric', AlgTypography.metric, '320 000 ₽'),
        ('rowStrong', AlgTypography.rowStrong, 'Подать заявление в ОСП'),
        ('otpDigit', AlgTypography.otpDigit, '4'),
        ('emptyTitle', AlgTypography.emptyTitle, 'Нет соединения'),
        ('avatarInitials', AlgTypography.avatarInitials, 'ИП'),
        ('avatarInitialsSm', AlgTypography.avatarInitialsSm, '2'),
        ('chipSm', AlgTypography.chipSm, 'НУЖНЫ ДАННЫЕ'),
        ('button', AlgTypography.button, 'Разобрать ситуацию'),
        ('buttonSm', AlgTypography.buttonSm, 'Ситуация изменилась'),
        ('buttonDense', AlgTypography.buttonDense, 'Скачать все документы'),
        ('buttonText', AlgTypography.buttonText, 'Не знаю'),
        ('body', AlgTypography.body, 'Основной текст. Межстрочный 1.55.'),
        ('label', AlgTypography.label, 'Есть исполнительный лист'),
        ('rowTitle', AlgTypography.rowTitle, 'Документы'),
        ('row', AlgTypography.row, 'Куда подавать'),
        ('formRow', AlgTypography.formRow, 'Работает официально'),
        ('formRowSelected', AlgTypography.formRowSelected, 'Не работает'),
        ('chip', AlgTypography.chip, 'Не платит'),
        ('chipMuted', AlgTypography.chipMuted, 'Скрывает доход'),
        ('emptyText', AlgTypography.emptyText, 'Проверьте интернет.'),
        ('secondary', AlgTypography.secondary, 'Анкета · шаг 2 из 5'),
        ('hint', AlgTypography.hint, 'Номер в формате 12345/26/77001-ИП'),
        ('caption', AlgTypography.caption, '5 из 16 рабочих дней'),
        ('caps', AlgTypography.caps, 'СЕЙЧАС · 2'),
        ('field', AlgTypography.field, '12345/26/77001-ИП'),
        ('fieldFilled', AlgTypography.fieldFilled, '12345/26/77001-ИП'),
        ('link', AlgTypography.link, 'условия использования'),
        ('splashWordmark', AlgTypography.splashWordmark, 'AlimentGo'),
        ('splashCaption', AlgTypography.splashCaption, 'ВЗЫСКАНИЕ АЛИМЕНТОВ'),
      ];
}

class _TypographyRow extends StatelessWidget {
  const _TypographyRow({
    required this.name,
    required this.style,
    required this.sample,
  });

  final String name;
  final TextStyle style;
  final String sample;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          SizedBox(
            width: 108,
            child: Text(
              name,
              style: AlgTypography.hint.copyWith(color: colors.onSurfaceMuted),
            ),
          ),
          Expanded(
            child: Text(sample, style: style.copyWith(color: colors.onSurface)),
          ),
        ],
      ),
    );
  }
}

class _ShapesList extends StatelessWidget {
  const _ShapesList();

  @override
  Widget build(BuildContext context) => Text(
    'radius: card ${AlgShapes.radiusCard} · sheet ${AlgShapes.radiusSheet} · '
    'field ${AlgShapes.radiusField} · tile ${AlgShapes.radiusTile} · '
    'pill ${AlgShapes.radiusPill} · badge ${AlgShapes.radiusBadge}\n'
    'screenPadding ${AlgShapes.screenPadding} · gridGap ${AlgShapes.gridGap} · '
    'tile ${AlgShapes.tile} · blur ${AlgShapes.blur}\n'
    'minTouch ${AlgShapes.minTouch} · иконки ${AlgShapes.iconXs}/'
    '${AlgShapes.iconSm}/${AlgShapes.iconMd}/${AlgShapes.iconLg}',
    style: AlgTypography.secondary.copyWith(
      color: context.alg.onSurfaceVariant,
    ),
  );
}

/// Каркас экрана — `AlgLayout` (SPEC §3).
class _LayoutList extends StatelessWidget {
  const _LayoutList();

  @override
  Widget build(BuildContext context) => Text(
    'headerPadding ${_insets(AlgLayout.headerPadding)} · '
    'rootHeaderPadding ${_insets(AlgLayout.rootHeaderPadding)}\n'
    'progressGapTop ${AlgLayout.progressGapTop} · '
    'screenGap ${AlgLayout.screenGap} · titleGapTop ${AlgLayout.titleGapTop}\n'
    'stickyBarPadding ${_insets(AlgLayout.stickyBarPadding)} + viewPadding\n'
    'twoUpGap ${AlgLayout.twoUpGap} · номер + дата '
    '${AlgLayout.numberFieldFlex}:${AlgLayout.dateFieldFlex}',
    style: AlgTypography.secondary.copyWith(
      color: context.alg.onSurfaceVariant,
    ),
  );

  static String _insets(EdgeInsets insets) =>
      '${insets.top.round()}·${insets.right.round()}·${insets.bottom.round()}'
      '·${insets.left.round()}';
}
