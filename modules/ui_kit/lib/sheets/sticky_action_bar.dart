import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/button_pair.dart';
import 'package:ui_kit/buttons/linked_text.dart';
import 'package:ui_kit/theme/alg_layout.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Липкая панель внизу экрана — слой L3 (SPEC §3, §5): `containerLow` 94 %,
/// грань сверху, размытие скролла под ней.
///
/// Здесь живёт главное действие экрана — одно, `primaryGlow lg54` (SPEC §7,
/// правило 4). Главное действие уже выполнено (документ подан, AG-0023
/// SPEC §7) — пара `secondary` без `primaryGlow`. Необратимое действие
/// экрана — `destructive lg54` без соседа: «Удалить навсегда» (D71).
/// Рядом с главным [companion] — только сопровождение, а не альтернатива: «Поделиться» + «Скачать .docx»; не помещаются рядом —
/// встают столбиком, главное сверху. Под кнопкой — [caption]
/// по центру: «Имена и адреса в модель не уходят». Подпись со ссылкой
/// («Уже есть аккаунт? Войти») — [captionLink] и [onCaptionTap].
///
/// **Где лежит:** последним элементом `Column` в `body` у `Scaffold`
/// (`resizeToAvoidBottomInset: true`), под `Expanded` со скроллом. Так панель
/// едет над клавиатурой — на S5 «Разобрать ситуацию» остаётся видна.
/// В `Scaffold.bottomNavigationBar` её не кладут: там она уходит под клавиатуру.
///
/// Низ — `MediaQuery.padding.bottom` (системная зона снизу) плюс собственный
/// отступ панели ([AlgLayout.stickyBarPadding]). Именно `padding`, а не
/// `viewPadding`: при открытой клавиатуре системной зоны под панелью нет,
/// `padding.bottom` = 0, и между кнопкой и клавиатурой остаются только 12.
/// 42 из макета — рамка iPhone, а не токен.
class StickyActionBar extends StatelessWidget {
  const StickyActionBar({
    required this.action,
    this.companion,
    this.caption,
    this.captionLink,
    this.onCaptionTap,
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

  /// Ссылка внутри [caption]: «Войти» в «Уже есть аккаунт? Войти».
  final String? captionLink;

  /// Нажатие подписи. С ним [caption] становится [LinkedText]: нажимается
  /// вся строка, зона — не меньше 48. Отступ над ней снимается — поля зоны
  /// нажатия сами отделяют подпись от кнопки.
  final VoidCallback? onCaptionTap;

  @override
  Widget build(BuildContext context) {
    // Проверка в `build`, а не в конструкторе: панель собирают `const`,
    // а поля кнопки в константном `assert` недоступны.
    assert(
      (action.variant == ButtonVariant.primaryGlow &&
              action.size == ButtonSize.lg54) ||
          // Необратимое действие экрана — «Удалить навсегда» (D71): без
          // соседа, чтобы рядом не стояло ничего, что можно нажать вместо.
          (action.variant == ButtonVariant.destructive &&
              action.size == ButtonSize.lg54 &&
              companion == null) ||
          (action.variant == ButtonVariant.secondary &&
              (companion?.variant ?? ButtonVariant.secondary) ==
                  ButtonVariant.secondary),
      'Главное действие StickyActionBar — primaryGlow lg54; необратимое — '
      'destructive lg54 без соседа; когда оно уже выполнено — пара secondary '
      '(SPEC §7, правило 4)',
    );
    final colors = context.alg;
    final second = companion;
    final hint = caption;
    final onHintTap = onCaptionTap;
    const padding = AlgLayout.stickyBarPadding;

    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow.withValues(alpha: _surfaceAlpha),
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        // `padding`, а не `viewPadding`: панель едет над клавиатурой, а там
        // системной зоны нет — иначе под кнопкой повисла бы пустая полоса 34.
        padding: padding.copyWith(
          bottom: padding.bottom + MediaQuery.paddingOf(context).bottom,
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
            if (hint != null && onHintTap != null)
              LinkedText(text: hint, link: captionLink ?? '', onTap: onHintTap)
            else if (hint != null) ...<Widget>[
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
