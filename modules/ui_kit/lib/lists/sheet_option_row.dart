import 'package:flutter/material.dart';
import 'package:ui_kit/controls/app_radio.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Радио-строка: один ответ из списка (SPEC §4).
///
/// В olamiz жила внутри шита выбора; шита в alimentgo нет, строка стоит
/// в потоке экрана и в `QuestionCard`.
class SheetOptionRow extends StatelessWidget {
  const SheetOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.isMuted = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 13,
  );

  static const double _gap = 12;

  final String label;

  /// Пояснение справа — короткое, одной строкой.
  final String? trailing;

  final bool selected;

  /// Выбор варианта. `null` — строка показывает выбор, но не меняет его.
  final VoidCallback? onTap;

  /// Приглушённая подпись: на вопрос уже ответили «Не знаю» (`QuestionCard`).
  /// Строка нажимается как обычно — нажатие и есть новый ответ.
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final value = trailing;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? colors.tintOf(colors.primary) : colors.glass,
          borderRadius: BorderRadius.circular(AlgShapes.radiusField),
          border: Border.all(
            color: selected
                ? colors.borderOf(colors.primary)
                : colors.outlineVariant,
          ),
        ),
        // MergeSemantics — радиокнопка и название варианта должны читаться
        // одним узлом, иначе скринридер объявляет безымянный переключатель.
        child: MergeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
            child: Padding(
              padding: _padding,
              child: Row(
                children: <Widget>[
                  AppRadio(selected: selected, onTap: onTap),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Text(
                      label,
                      style: AlgTypography.label.copyWith(
                        color: switch ((selected, isMuted)) {
                          (true, _) => colors.onSurface,
                          (false, true) => colors.onSurfaceDisabled,
                          (false, false) => colors.onSurfaceVariant,
                        },
                      ),
                    ),
                  ),
                  if (value != null) ...<Widget>[
                    const SizedBox(width: _gap),
                    Text(
                      value,
                      style: AlgTypography.chip.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
