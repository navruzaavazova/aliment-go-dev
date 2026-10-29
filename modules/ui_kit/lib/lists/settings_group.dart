import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/lists/section_caps.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Группа настроек профиля S11 (SPEC AG-0032 §2): заголовок капсом
/// и строки на одном стекле, между строками — грань `outlineVariant`.
///
/// Без [title] — отдельная карточка: «Удалить аккаунт и данные» под группой
/// «АККАУНТ».
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.rows, this.title, super.key});

  static const double _titleGap = 8;

  final String? title;
  final List<SettingsRow> rows;

  @override
  Widget build(BuildContext context) {
    final caps = title;
    final divider = ColoredBox(
      color: context.alg.outlineVariant,
      child: const SizedBox(height: 1, width: double.infinity),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (caps != null) ...<Widget>[
          SectionCaps(title: caps),
          const SizedBox(height: _titleGap),
        ],
        GlassPanel(
          child: Column(
            children: <Widget>[
              for (final (index, row) in rows.indexed) ...<Widget>[
                if (index > 0) divider,
                row,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Тон строки настроек.
enum SettingsRowTone {
  /// Обычная строка: иконка `onSurfaceVariant`, подпись `onSurface`.
  normal,

  /// Действие без последствий для данных: «Выйти» — `accentText`.
  accent,

  /// Необратимое действие: «Удалить аккаунт и данные» — `error`.
  error,
}

/// Строка группы настроек: иконка 20, подпись и необязательная вторая
/// строка, справа — [value] или шеврон.
///
/// Высота 52 — она же тач-зона. Без [onTap] строка не нажимается и не
/// объявляет себя кнопкой: «Версия».
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.hasChevron = false,
    this.tone = SettingsRowTone.normal,
    this.onTap,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  );
  static const double _minHeight = 52;
  static const double _iconSize = 20;
  static const double _gap = 12;
  static const double _subtitleGap = 2;

  final IconData icon;
  final String title;

  /// Вторая строка под подписью: «Если план не подходит к вашей ситуации».
  final String? subtitle;

  /// Значение справа: «1.0.0 (42)».
  final String? value;

  /// Шеврон справа — строка ведёт на экран.
  final bool hasChevron;

  final SettingsRowTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final (iconColor, titleColor) = switch (tone) {
      SettingsRowTone.normal => (colors.onSurfaceVariant, colors.onSurface),
      SettingsRowTone.accent => (colors.accentText, colors.accentText),
      SettingsRowTone.error => (colors.error, colors.error),
    };
    final caption = subtitle;
    final trailing = value;

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: _padding,
        child: Row(
          children: <Widget>[
            Icon(icon, size: _iconSize, color: iconColor),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AlgTypography.row.copyWith(color: titleColor),
                  ),
                  if (caption != null) ...<Widget>[
                    const SizedBox(height: _subtitleGap),
                    Text(
                      caption,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: _gap),
              Text(
                trailing,
                style: AlgTypography.row.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ],
            if (hasChevron) ...<Widget>[
              const SizedBox(width: _gap),
              Icon(
                AlgIcons.chevronRight,
                size: _iconSize,
                color: colors.onSurfaceMuted,
              ),
            ],
          ],
        ),
      ),
    );

    final tap = onTap;
    if (tap == null) return MergeSemantics(child: row);

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: row,
      ),
    );
  }
}
