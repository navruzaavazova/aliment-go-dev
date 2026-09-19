import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Тон диалога — иконка и цвет её круга.
enum ConfirmDialogTone {
  /// Получилось: `check_circle` с заливкой на тинте `success`.
  success,

  /// Не получилось: `error` на тинте `error`.
  error,
}

/// Чем закрыли диалог.
enum ConfirmDialogAction {
  /// Главная кнопка.
  primary,

  /// Ссылка под кнопкой — или системная «назад», когда ссылка есть.
  secondary,
}

/// Диалог результата уже отправленного действия (SPEC §4 модуля входа):
/// «Ссылка отправлена», «Письмо не отправилось».
///
/// Диалог законен только так: он сообщает итог действия и уводит с экрана.
/// Вопросы по ходу экрана решает `AlertCard` в потоке. Геометрия — карточка
/// кита, а не системный `AlertDialog`.
///
/// Как виджет — сама карточка (галерея, снимки). Показ поверх экрана —
/// `ConfirmDialog(…).show(context)`, как у `Toast`: скрим на весь экран,
/// в том числе поверх липкой панели.
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    required this.tone,
    required this.title,
    required this.message,
    required this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  /// Появление: скрим — прозрачность, карточка — прозрачность и сдвиг снизу.
  static const Duration motion = Duration(milliseconds: 200);

  /// Сдвиг карточки при появлении.
  static const double slideOffset = 8;

  /// Поля карточки от краёв экрана.
  static const double screenMargin = 24;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(20, 22, 20, 18);
  static const double _circleSize = 56;
  static const double _iconSize = 26;
  static const double _titleGap = 14;
  static const double _messageGap = 4;
  static const double _actionsGap = 18;
  static const double _secondaryGap = 10;

  /// Тень — единственная у карточки во всём продукте: диалог лежит над
  /// скримом, и без неё карточка сливается с затемнённым экраном.
  static const double _shadowBlur = 44;
  static const Offset _shadowOffset = Offset(0, 16);

  final ConfirmDialogTone tone;
  final String title;
  final String message;

  /// Главное действие — кнопка `primaryGlow lg54`.
  final String actionLabel;

  /// Нажатие главной кнопки. При показе через [show] диалог после него
  /// закрывается сам и возвращает [ConfirmDialogAction.primary] — итог
  /// удобнее читать из `Future`, чем ловить колбэком.
  final VoidCallback? onAction;

  /// Второй выход ссылкой под кнопкой: «Вернуться ко входу».
  final String? secondaryLabel;

  /// Нажатие ссылки; при показе — как у [onAction], итог
  /// [ConfirmDialogAction.secondary].
  final VoidCallback? onSecondary;

  /// Показывает диалог поверх всего приложения и ждёт, чем его закроют.
  ///
  /// Правила SPEC держатся здесь, а не у вызывающего: модальный, тап
  /// по скриму не закрывает; системная «назад» — вторичное действие
  /// ([ConfirmDialogAction.secondary]), а без него — закрытие: `null`.
  /// Что значит `null` (закрыли «назад» или сняли диалог снаружи), решает
  /// вызывающий — роутер экрана.
  ///
  /// Появление — [motion]; при «уменьшить движение» диалог встаёт сразу
  /// и без сдвига.
  Future<ConfirmDialogAction?> show(BuildContext context) {
    final isReduced = MediaQuery.disableAnimationsOf(context);
    final slide = isReduced ? 0.0 : slideOffset;

    return showGeneralDialog<ConfirmDialogAction>(
      context: context,
      barrierColor: context.alg.scrim,
      transitionDuration: isReduced ? Duration.zero : motion,
      pageBuilder: (dialogContext, _, _) => _ConfirmDialogPage(
        hasSecondary: secondaryLabel != null,
        child: _closingOn(dialogContext),
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = animation.drive(CurveTween(curve: Curves.easeOut));

        return FadeTransition(
          opacity: curved,
          child: AnimatedBuilder(
            animation: curved,
            builder: (_, card) => Transform.translate(
              offset: Offset(0, slide * (1 - curved.value)),
              child: card,
            ),
            child: child,
          ),
        );
      },
    );
  }

  /// Та же карточка, но действия после себя снимают диалог с итогом.
  ConfirmDialog _closingOn(BuildContext dialogContext) {
    void close(ConfirmDialogAction action, VoidCallback? callback) {
      callback?.call();
      Navigator.of(dialogContext).pop(action);
    }

    return ConfirmDialog(
      tone: tone,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: () => close(ConfirmDialogAction.primary, onAction),
      secondaryLabel: secondaryLabel,
      onSecondary: () => close(ConfirmDialogAction.secondary, onSecondary),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final secondary = secondaryLabel;

    // Диалог — отдельный маршрут: скринридер объявляет его по заголовку.
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.containerLow,
          borderRadius: BorderRadius.circular(AlgShapes.radiusCard),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.sheetShadow,
              blurRadius: _shadowBlur,
              offset: _shadowOffset,
            ),
          ],
        ),
        child: Padding(
          padding: _padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(child: _ToneCircle(tone: tone)),
              const SizedBox(height: _titleGap),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AlgTypography.h1.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: _messageGap),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AlgTypography.secondary.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: _actionsGap),
              AppButton(
                label: actionLabel,
                onTap: onAction,
                variant: ButtonVariant.primaryGlow,
              ),
              if (secondary != null) ...<Widget>[
                const SizedBox(height: _secondaryGap),
                Center(
                  child: TextLink(
                    label: secondary,
                    onTap: onSecondary,
                    size: TextLinkSize.caption,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Круг 56 с иконкой тона: тинт и граница цвета тона.
class _ToneCircle extends StatelessWidget {
  const _ToneCircle({required this.tone});

  final ConfirmDialogTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final color = _colorOf(colors, tone);

    return Container(
      width: ConfirmDialog._circleSize,
      height: ConfirmDialog._circleSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.tintOf(color),
        shape: BoxShape.circle,
        border: Border.all(color: colors.borderOf(color)),
      ),
      child: switch (tone) {
        // Готово — залитый `check_circle`, как у готового документа;
        // ошибка в пакете нарисована контуром.
        ConfirmDialogTone.success => Icon(
          AlgIcons.checkCircle,
          size: ConfirmDialog._iconSize,
          color: color,
          fill: 1,
        ),
        ConfirmDialogTone.error => Icon(
          AlgIcons.error,
          size: ConfirmDialog._iconSize,
          color: color,
        ),
      },
    );
  }

  static Color _colorOf(AlgColors colors, ConfirmDialogTone tone) =>
      switch (tone) {
        ConfirmDialogTone.success => colors.success,
        ConfirmDialogTone.error => colors.error,
      };
}

/// Страница диалога: карточка по центру с полями от краёв и скролл, если
/// экран низкий, а шрифт крупный.
///
/// Системная «назад» при втором выходе — это он: `PopScope` снимает диалог
/// с [ConfirmDialogAction.secondary]. Без второго выхода «назад» просто
/// закрывает диалог — результат `null`.
class _ConfirmDialogPage extends StatelessWidget {
  const _ConfirmDialogPage({required this.hasSecondary, required this.child});

  final bool hasSecondary;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<ConfirmDialogAction>(
    canPop: !hasSecondary,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;

      Navigator.of(context).pop(ConfirmDialogAction.secondary);
    },
    // Маршрут диалога лежит вне `Scaffold`: `Material` нужен тексту и инку
    // кнопки, прозрачный — чтобы не перекрыть скрим и тень карточки.
    child: Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: ConfirmDialog.screenMargin,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}
