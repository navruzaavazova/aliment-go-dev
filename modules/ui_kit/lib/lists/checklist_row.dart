import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/controls/app_checkbox.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Что за отметка в строке.
///
/// В alimentgo — только `checkbox` (SPEC §4).
enum ChecklistVariant {
  /// Пункт, который отмечает человек: несколько ответов, дисклеймер, согласие.
  checkbox,

  /// Факт, отмеченный системой: менять нечего.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  fact,
}

/// Чекбокс-строка: несколько ответов, дисклеймер, согласие (SPEC §4).
///
/// Строка — сама себе тач-зона (≥ 52): чекбокс 26 внутри своей зоны
/// не имеет. Отмеченная строка уходит из стекла в зелёный тинт.
class ChecklistRow extends StatelessWidget {
  const ChecklistRow({
    required this.title,
    required this.checked,
    this.onChanged,
    this.variant = ChecklistVariant.checkbox,
    this.isMuted = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 13,
    vertical: 12,
  );

  static const double _minHeight = 52;
  static const double _gap = 12;
  static const double _factGap = 8;
  static const double _factIconSize = 18;

  final String title;
  final bool checked;
  final ValueChanged<bool>? onChanged;
  final ChecklistVariant variant;

  /// Приглушённая подпись: на вопрос уже ответили «Не знаю» (`QuestionCard`).
  /// Строка нажимается как обычно — нажатие и есть новый ответ.
  final bool isMuted;

  @override
  Widget build(BuildContext context) => switch (variant) {
    ChecklistVariant.checkbox => _CheckboxRow(
      title: title,
      checked: checked,
      onChanged: onChanged,
      isMuted: isMuted,
    ),
    ChecklistVariant.fact => _FactRow(title: title),
  };
}

class _CheckboxRow extends StatelessWidget {
  const _CheckboxRow({
    required this.title,
    required this.checked,
    required this.onChanged,
    required this.isMuted,
  });

  final String title;
  final bool checked;
  final ValueChanged<bool>? onChanged;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    // MergeSemantics — иначе скринридер читает безымянный чекбокс отдельно
    // от текста пункта: отметка и подпись должны быть одним узлом.
    final content = MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: ChecklistRow._minHeight),
        child: Padding(
          padding: ChecklistRow._padding,
          child: Row(
            children: <Widget>[
              AppCheckbox(
                value: checked,
                onChanged: onChanged,
                color: colors.success,
              ),
              const SizedBox(width: ChecklistRow._gap),
              Expanded(
                child: Text(
                  title,
                  style: AlgTypography.label.copyWith(
                    color: switch ((checked, isMuted)) {
                      (true, _) => colors.onSurface,
                      (false, true) => colors.onSurfaceDisabled,
                      (false, false) => colors.onSurfaceVariant,
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return GestureDetector(
      onTap: onChanged == null ? null : () => onChanged?.call(!checked),
      behavior: HitTestBehavior.opaque,
      child: checked
          // Отмеченный пункт уходит из стекла в зелёный тинт: сколько
          // осталось проверить, видно одним взглядом на список.
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: colors.tintOf(colors.success),
                borderRadius: BorderRadius.circular(AlgShapes.radiusField),
                border: Border.all(color: colors.borderOf(colors.success)),
              ),
              child: content,
            )
          : GlassPanel(radius: AlgShapes.radiusField, child: content),
    );
  }
}

/// Факт, зафиксированный платформой: галочка и текст, менять нечего.
class _FactRow extends StatelessWidget {
  const _FactRow({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Row(
      children: <Widget>[
        Icon(
          AlgIcons.check,
          size: ChecklistRow._factIconSize,
          color: colors.success,
        ),
        const SizedBox(width: ChecklistRow._factGap),
        Flexible(
          child: Text(
            title,
            style: AlgTypography.chip.copyWith(color: colors.onSurface),
          ),
        ),
      ],
    );
  }
}
