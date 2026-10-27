import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/icon_action.dart';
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

  /// Нужен аккаунт: `lock` цвета `accentText` на тинте `primary`
  /// (стена аккаунта S5-guest, SPEC модуля 04 §4).
  account,
}

/// Как нарисовано второе действие.
enum ConfirmSecondaryStyle {
  /// Ссылка под кнопкой: «Вернуться ко входу». Второй выход — запасной.
  link,

  /// Кнопка `secondary lg54` под главной: два равноправных пути
  /// («Создать аккаунт» · «У меня уже есть аккаунт»).
  button,

  /// «Отмена» `text sm46` под главной — у вопроса перед действием
  /// (AG-0031: «Удалить дело?», «Завершить дело?»).
  cancel,
}

/// Что значит системная «назад», когда у диалога есть второе действие.
enum ConfirmBackBehavior {
  /// «Назад» — это второе действие ([ConfirmDialogAction.secondary]):
  /// «Письмо не отправилось» → «Вернуться ко входу».
  secondary,

  /// «Назад» закрывает диалог без выбора — итог `null`, экран под ним
  /// остаётся: стена аккаунта (SPEC модуля 04 §4).
  dismiss,
}

/// Чем закрыли диалог.
enum ConfirmDialogAction {
  /// Главная кнопка.
  primary,

  /// Второе действие — или системная «назад», когда оно есть и
  /// [ConfirmBackBehavior.secondary].
  secondary,
}

/// Диалог поверх экрана — карточка кита, а не системный `AlertDialog`.
///
/// Законен в трёх случаях:
/// - итог уже отправленного действия (SPEC §4 модуля входа): «Ссылка
///   отправлена», «Письмо не отправилось» — сообщает итог и уводит с экрана;
/// - стена перед действием, которое без неё невозможно (SPEC модуля 04 §4):
///   «Нужен аккаунт» — экран под скримом остаётся, введённое сохранено;
/// - подтверждение действия, которое трудно отменить (AG-0031): «Удалить
///   дело?», «Завершить дело?». Это вопрос — без круга тона ([tone] `null`),
///   текст по левому краю, [details], [footnote] и «Отмена».
///
/// Вопросы по ходу экрана решает `AlertCard` в потоке, а не диалог.
///
/// Как виджет — сама карточка (галерея, снимки). Показ поверх экрана —
/// `ConfirmDialog(…).show(context)`, как у `Toast`: скрим на весь экран,
/// в том числе поверх липкой панели.
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    required this.title,
    required this.message,
    required this.actionLabel,
    this.tone,
    this.secondaryMessage,
    this.details,
    this.footnote,
    this.actionVariant = ButtonVariant.primaryGlow,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryStyle = ConfirmSecondaryStyle.link,
    this.backBehavior = ConfirmBackBehavior.secondary,
    this.showClose = false,
    this.onClose,
    this.closeSemanticsLabel,
    super.key,
  }) : assert(
         !showClose || closeSemanticsLabel != null,
         'Крестику нужна подпись для скринридера',
       );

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
  static const double _questionMessageGap = 8;
  static const double _detailsGap = 14;
  static const double _footnoteGap = 12;
  static const double _cancelGap = 4;
  static const double _actionsGap = 18;
  static const double _secondaryGap = 10;
  static const double _secondaryButtonGap = 8;

  /// Тень — единственная у карточки во всём продукте: диалог лежит над
  /// скримом, и без неё карточка сливается с затемнённым экраном.
  static const double _shadowBlur = 44;
  static const Offset _shadowOffset = Offset(0, 16);

  /// Круг тона над заголовком; `null` — вопрос перед действием: без круга,
  /// по левому краю (AG-0031).
  final ConfirmDialogTone? tone;

  final String title;
  final String message;

  /// Второй абзац текста — у вопроса («Завершить дело?»).
  final String? secondaryMessage;

  /// Слот под текстом — `ConfirmDetailsList`: что пропадёт с делом.
  final Widget? details;

  /// Сноска под плашкой `caption`: «Скачанные .docx на телефоне останутся».
  final String? footnote;

  /// Главное действие. `primaryGlow` — `lg54`; `primary` и `destructive`
  /// у вопроса — `md50` (кадры `delete`, `close`).
  final String actionLabel;

  final ButtonVariant actionVariant;

  /// Нажатие главной кнопки. При показе через [show] диалог после него
  /// закрывается сам и возвращает [ConfirmDialogAction.primary] — итог
  /// удобнее читать из `Future`, чем ловить колбэком.
  final VoidCallback? onAction;

  /// Второй выход под главной кнопкой: ссылкой «Вернуться ко входу»
  /// или кнопкой — [secondaryStyle].
  final String? secondaryLabel;

  /// Нажатие ссылки; при показе — как у [onAction], итог
  /// [ConfirmDialogAction.secondary].
  final VoidCallback? onSecondary;

  /// Ссылка или кнопка — для второго действия.
  final ConfirmSecondaryStyle secondaryStyle;

  /// Системная «назад» при втором действии; без него «назад» всегда
  /// закрывает диалог с `null`.
  final ConfirmBackBehavior backBehavior;

  /// Крестик в правом верхнем углу карточки — выход без выбора, как
  /// системная «назад» при [ConfirmBackBehavior.dismiss]. Нужен там, где
  /// системной «назад» нет (iOS), а диалог — стена: «Нужен аккаунт» на S5.
  /// По умолчанию выключен: у итога действия выход — его кнопки.
  final bool showClose;

  /// Нажатие крестика; при показе через [show] диалог закрывается сам
  /// с `null`.
  final VoidCallback? onClose;

  /// Что делает крестик — для скринридера: текста у него нет.
  final String? closeSemanticsLabel;

  /// Показывает диалог поверх всего приложения и ждёт, чем его закроют.
  ///
  /// Правила SPEC держатся здесь, а не у вызывающего: модальный, тап
  /// по скриму не закрывает; системная «назад» — вторичное действие
  /// ([ConfirmDialogAction.secondary]), а без него или при
  /// [ConfirmBackBehavior.dismiss] — закрытие: `null`. Крестик
  /// ([showClose]) — тоже `null`.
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
        isBackSecondary:
            secondaryLabel != null &&
            backBehavior == ConfirmBackBehavior.secondary,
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
    void close(ConfirmDialogAction? action, VoidCallback? callback) {
      callback?.call();
      Navigator.of(dialogContext).pop(action);
    }

    return ConfirmDialog(
      tone: tone,
      title: title,
      message: message,
      secondaryMessage: secondaryMessage,
      details: details,
      footnote: footnote,
      actionVariant: actionVariant,
      actionLabel: actionLabel,
      onAction: () => close(ConfirmDialogAction.primary, onAction),
      secondaryLabel: secondaryLabel,
      onSecondary: () => close(ConfirmDialogAction.secondary, onSecondary),
      secondaryStyle: secondaryStyle,
      backBehavior: backBehavior,
      showClose: showClose,
      onClose: () => close(null, onClose),
      closeSemanticsLabel: closeSemanticsLabel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final secondary = secondaryLabel;
    final closeLabel = closeSemanticsLabel;
    final isQuestion = tone == null;

    final card = DecoratedBox(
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
            if (tone case final tone?) ...<Widget>[
              Center(child: _ToneCircle(tone: tone)),
              const SizedBox(height: _titleGap),
            ],
            Text(
              title,
              textAlign: isQuestion ? TextAlign.start : TextAlign.center,
              style: AlgTypography.h1.copyWith(color: colors.onSurface),
            ),
            for (final paragraph in <String?>[message, secondaryMessage])
              if (paragraph != null) ...<Widget>[
                SizedBox(
                  height: isQuestion ? _questionMessageGap : _messageGap,
                ),
                Text(
                  paragraph,
                  textAlign: isQuestion ? TextAlign.start : TextAlign.center,
                  style:
                      (isQuestion ? AlgTypography.row : AlgTypography.secondary)
                          .copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            if (details case final details?) ...<Widget>[
              const SizedBox(height: _detailsGap),
              details,
            ],
            if (footnote case final footnote?) ...<Widget>[
              const SizedBox(height: _footnoteGap),
              Text(
                footnote,
                style: AlgTypography.caption.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ],
            const SizedBox(height: _actionsGap),
            AppButton(
              label: actionLabel,
              onTap: onAction,
              variant: actionVariant,
              size: actionVariant == ButtonVariant.primaryGlow
                  ? ButtonSize.lg54
                  : ButtonSize.md50,
            ),
            if (secondary != null)
              ...switch (secondaryStyle) {
                ConfirmSecondaryStyle.link => <Widget>[
                  const SizedBox(height: _secondaryGap),
                  Center(
                    child: TextLink(
                      label: secondary,
                      onTap: onSecondary,
                      size: TextLinkSize.caption,
                    ),
                  ),
                ],
                ConfirmSecondaryStyle.button => <Widget>[
                  const SizedBox(height: _secondaryButtonGap),
                  AppButton(
                    label: secondary,
                    onTap: onSecondary,
                    variant: ButtonVariant.secondary,
                  ),
                ],
                ConfirmSecondaryStyle.cancel => <Widget>[
                  const SizedBox(height: _cancelGap),
                  AppButton(
                    label: secondary,
                    onTap: onSecondary,
                    variant: ButtonVariant.text,
                    size: ButtonSize.sm46,
                  ),
                ],
              },
          ],
        ),
      ),
    );

    // Диалог — отдельный маршрут: скринридер объявляет его по заголовку.
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: showClose && closeLabel != null
          // Крестик — в углу поверх полей карточки: круг тона по центру
          // до угла не достаёт, а тап-зона остаётся 48.
          ? Stack(
              children: <Widget>[
                card,
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconAction(
                    icon: AlgIcons.close,
                    onTap: onClose,
                    semanticLabel: closeLabel,
                  ),
                ),
              ],
            )
          : card,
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
        // Круг — цвета `primary`, а замок — `accentText`: на тинте `primary`
        // он контрастнее самого `primary` (SPEC модуля 04 §4).
        ConfirmDialogTone.account => Icon(
          AlgIcons.lock,
          size: ConfirmDialog._iconSize,
          color: colors.accentText,
        ),
      },
    );
  }

  static Color _colorOf(AlgColors colors, ConfirmDialogTone tone) =>
      switch (tone) {
        ConfirmDialogTone.success => colors.success,
        ConfirmDialogTone.error => colors.error,
        ConfirmDialogTone.account => colors.primary,
      };
}

/// Страница диалога: карточка по центру с полями от краёв и скролл, если
/// экран низкий, а шрифт крупный.
///
/// [isBackSecondary] — системная «назад» значит второе действие: `PopScope`
/// снимает диалог с [ConfirmDialogAction.secondary]. Иначе «назад» просто
/// закрывает диалог — результат `null`.
class _ConfirmDialogPage extends StatelessWidget {
  const _ConfirmDialogPage({
    required this.isBackSecondary,
    required this.child,
  });

  final bool isBackSecondary;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<ConfirmDialogAction>(
    canPop: !isBackSecondary,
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
