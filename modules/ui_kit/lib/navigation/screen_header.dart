import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/icon_circle_button.dart';
import 'package:ui_kit/feedback/step_progress.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_layout.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Вид шапки экрана. В alimentgo — только `back` (SPEC §4).
///
/// `home` olamiz (выбор района и колокол) не перенесён: он доменный.
/// Корневой экран alimentgo собирает свою шапку — `display` слева
/// и `IconCircleButton` справа (SPEC §3).
enum HeaderVariant {
  /// Внутренний экран: назад, заголовок и подзаголовок-контекст.
  back,

  /// Модальный экран: крестик, заголовок и подтверждение.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его
  /// не показывают, в экранах не брать.
  modal,
}

/// Шапка экрана. Не `AppBar`: у кита своя высота, свои отступы и свой набор
/// вариантов. Поля — [AlgLayout.headerPadding]; шапка не скроллится.
///
/// Подзаголовок у `back` — контекст экрана: «Анкета · шаг 2 из 5»
/// (SPEC §3). [progress] рисует `StepProgress` под ним — прогресс анкеты.
/// Без подзаголовка — экраны вне дела, где контекста нет: профиль S11
/// (D71).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    this.variant = HeaderVariant.back,
    this.subtitle,
    this.progress,
    this.onLeadingTap,
    this.leadingIcon = AlgIcons.arrowBack,
    this.actionLabel,
    this.onAction,
    this.trailing,
    super.key,
  });

  static const double _gap = 12;

  final HeaderVariant variant;
  final String title;

  /// Контекст экрана под заголовком. `null` — экран вне дела (профиль S11):
  /// контекста нет, заголовок один (D71).
  final String? subtitle;

  /// Доля пройденного для `StepProgress` под шапкой: 0–1. `null` — без полосы.
  final double? progress;

  /// Назад или закрыть.
  ///
  /// У `back` без обработчика кнопки нет вовсе: корню потока (вход после
  /// старта) возвращаться некуда, а кружок без действия выглядит сломанным.
  /// Высота шапки при этом та же — заголовок не прыгает между экранами.
  final VoidCallback? onLeadingTap;

  /// Кнопка слева у `back`: «назад» или крестик — последний шаг потока,
  /// который закрывается целиком, а не на шаг назад (шаг 2 удаления
  /// аккаунта, D71). Подпись для скринридера — по иконке.
  final IconData leadingIcon;

  /// Подпись действия в модальной шапке: «Готово».
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Кнопка справа у `back` — `IconCircleButton`: «Действия с делом»
  /// `more_horiz` на S3 (AG-0031). `null` — нет.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final value = progress;

    return Padding(
      padding: AlgLayout.headerPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          switch (variant) {
            HeaderVariant.back => _BackHeader(
              title: title,
              subtitle: subtitle,
              onTap: onLeadingTap,
              icon: leadingIcon,
              trailing: trailing,
            ),
            HeaderVariant.modal => _ModalHeader(
              title: title,
              onClose: onLeadingTap,
              actionLabel: actionLabel,
              onAction: onAction,
            ),
          },
          if (value != null) ...<Widget>[
            const SizedBox(height: AlgLayout.progressGapTop),
            StepProgress(value: value),
          ],
        ],
      ),
    );
  }
}

class _BackHeader extends StatelessWidget {
  const _BackHeader({
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.icon,
    required this.trailing,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = subtitle;
    final back = onTap;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
      child: Row(
        children: <Widget>[
          if (back != null) ...<Widget>[
            IconCircleButton(
              icon: icon,
              onTap: back,
              semanticLabel: icon == AlgIcons.close
                  ? context.locale.kitA11yClose
                  : context.locale.kitA11yBack,
            ),
            const SizedBox(width: ScreenHeader._gap),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AlgTypography.h2.copyWith(color: colors.onSurface),
                ),
                if (caption != null)
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AlgTypography.caption.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing case final action?) ...<Widget>[
            const SizedBox(width: ScreenHeader._gap),
            action,
          ],
        ],
      ),
    );
  }
}

class _ModalHeader extends StatelessWidget {
  const _ModalHeader({
    required this.title,
    required this.onClose,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final VoidCallback? onClose;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final label = actionLabel;

    return Row(
      children: <Widget>[
        IconCircleButton(
          icon: AlgIcons.close,
          onTap: onClose,
          variant: IconButtonVariant.glass,
          semanticLabel: context.locale.kitA11yClose,
        ),
        const SizedBox(width: ScreenHeader._gap),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AlgTypography.h2.copyWith(color: colors.onSurface),
          ),
        ),
        if (label != null) ...<Widget>[
          const SizedBox(width: ScreenHeader._gap),
          _HeaderAction(label: label, onTap: onAction),
        ],
      ],
    );
  }
}

/// Кнопка подтверждения в модальной шапке.
///
/// Не `AppButton`: в ките она 38 в высоту, а такого размера в `ButtonSize` нет.
/// Зона нажатия добирается до [AlgShapes.minTouch] прозрачными полями.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.label, required this.onTap});

  static const double _height = 38;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 18);

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: AlgShapes.minTouch,
          child: Center(
            heightFactor: 1,
            child: Container(
              height: _height,
              padding: _padding,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(AlgShapes.radiusPill),
              ),
              child: Text(
                label,
                style: AlgTypography.rowTitle.copyWith(color: colors.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
