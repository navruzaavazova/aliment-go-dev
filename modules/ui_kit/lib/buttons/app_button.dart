import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_kit/feedback/spinner.dart';
import 'package:ui_kit/theme/alg_colors.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Вариант кнопки. Выключенное состояние — не вариант, а состояние: одна
/// и та же кнопка гаснет, а не превращается в другую. Гасит её `isEnabled:
/// false`, `onTap: null` и `isLoading: true` — все три одинаково.
///
/// В alimentgo (SPEC §4): `primaryGlow lg54` · `primary lg54` ·
/// `secondary md50` · `text sm46`.
enum ButtonVariant {
  /// Главное действие экрана со свечением. Одно на экран, всегда в липкой
  /// панели и всегда `lg54` (SPEC §7, правило 4).
  primaryGlow,

  /// Обычное основное действие.
  primary,

  /// Второстепенное действие рядом с основным.
  secondary,

  /// Опасное действие.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  destructive,

  /// Действие без заливки: «Отмена», «Не знаю».
  text,
}

/// Заливка кнопки — неопределённый прогресс ожидания, пока данные в пути.
///
/// Прогресс неизвестен, поэтому фаз две: полоса растёт до
/// [AppButton.fillRunExtent] и держится там, а когда дождались — дотягивается
/// до конца. Пока заливка идёт, кнопка не нажимается.
enum ButtonFill {
  /// Заливки нет — обычная кнопка.
  none,

  /// Ждём: полоса растёт до [AppButton.fillRunExtent] и держится.
  running,

  /// Дождались: полоса дотягивается до конца. Недорисованную первую фазу
  /// не обрывает — сначала заканчивает её: мигание хуже лишних миллисекунд.
  completing,
}

/// Размер кнопки. Начертание текста задаётся размером, а не вариантом:
/// две кнопки одной высоты выглядят одинаково.
enum ButtonSize {
  /// Главная кнопка экрана.
  lg54(54, AlgTypography.button),

  /// Кнопка в строке и в липкой панели.
  md50(50, AlgTypography.buttonSm),

  /// Компактная кнопка и «Отмена».
  sm46(46, AlgTypography.buttonText);

  const ButtonSize(this.height, this.textStyle);

  final double height;
  final TextStyle textStyle;
}

/// Кнопка кита.
///
/// Заливка, граница и цвет текста берутся из [variant] и состояния, а размер
/// и начертание — из [size]. Снаружи задаются только смысл и текст.
///
/// [expanded] по умолчанию `true` — кнопка занимает всю ширину, как на экранах
/// кита; `false` нужен там, где она стоит в строке или по центру.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onTap,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.lg54,
    this.isLoading = false,
    this.isBusy = false,
    this.isEnabled = true,
    this.fill = ButtonFill.none,
    this.leading,
    this.expanded = true,
    this.labelStyle,
    super.key,
  });

  /// Горизонтальные поля кнопки, которая не тянется на всю ширину.
  static const double _contentPadding = 26;

  /// Поля текстовой кнопки: заливки нет, поле — только зона нажатия, и широкое
  /// поле без нужды отнимало место у подписи при крупном шрифте.
  static const double _textContentPadding = 12;

  /// Промежуток между иконкой (или индикатором) и текстом.
  static const double _leadingGap = 10;

  /// Свечение главного действия: L2 из кита — вместо тени.
  static const double _glowBlur = 24;
  static const double _glowAlpha = 0.4;

  /// Первая фаза заливки: полоса растёт до [fillRunExtent] ширины
  /// за [fillRunDuration] по [fillRunCurve] (`tokens.json` → `motion`).
  static const Duration fillRunDuration = Duration(milliseconds: 550);
  static const double fillRunExtent = 0.9;
  static const Curve fillRunCurve = Cubic(0.25, 0.8, 0.35, 1);

  /// Вторая фаза: дотяжка до конца, когда ожидание кончилось.
  static const Duration fillCompleteDuration = Duration(milliseconds: 120);

  final String label;

  /// Действие кнопки. `null` — кнопка выключена: у выключенного действия
  /// нет обработчика, и придумывать пустой, чтобы «просто показать кнопку»,
  /// не надо.
  final VoidCallback? onTap;
  final ButtonVariant variant;
  final ButtonSize size;

  /// Действие кнопки уже идёт: спиннер вместо иконки, и кнопка выключена —
  /// нажимать нечего, пока не пришёл ответ.
  final bool isLoading;

  /// В фоне считается то, что кнопка покажет, но **нажать можно уже сейчас**.
  ///
  /// Отличие от [isLoading] принципиальное: там ответа ждёт само действие,
  /// здесь — только надпись: гасить кнопку значило бы заставлять ждать
  /// число, которое на действие не влияет.
  final bool isBusy;

  final bool isEnabled;

  /// Заливка ожидания поверх кнопки: трек и растущая полоса
  /// (`primaryFillTrack` / `primaryFillBar`), подпись — `onPrimary`.
  /// Пока она не [ButtonFill.none], кнопка не нажимается, но не гаснет:
  /// заливка объясняет ожидание, а не выключает действие.
  final ButtonFill fill;

  /// Иконка перед текстом.
  final IconData? leading;

  final bool expanded;

  /// Стиль метки вместо стиля размера — только из [AlgTypography]; цвет
  /// всё равно ставит кнопка по варианту и состоянию. `null` — стиль размера.
  /// Нужен там, где вёрстка экрана расходится со шкалой размеров: длинная
  /// метка — [AlgTypography.buttonDense] при `lg54`.
  final TextStyle? labelStyle;

  /// Выключена: сказано явно, действия нет или оно уже идёт.
  ///
  /// Единственное правило и для вида, и для нажатия: пока их считали
  /// по-разному, кнопка выходила активной с виду, но мёртвой.
  bool get _isOff => !isEnabled || onTap == null || isLoading || _isFilling;

  bool get _isFilling => fill != ButtonFill.none;

  /// Ширина содержимого кнопки без полей: иконка или спиннер, промежуток
  /// и подпись одной строкой при [textScaler].
  ///
  /// Нужна тем, кто решает, помещается ли кнопка в отведённое место, не
  /// обрезая подпись (`ButtonPair`): состав содержимого знает только кнопка.
  double contentWidth(TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: labelStyle ?? size.textStyle),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final labelWidth = painter.width;
    painter.dispose();

    final hasLeading = isLoading || isBusy || leading != null;

    // Иконка 20 шире спиннера 18 — берём большее, чтобы не гадать, что покажется.
    return hasLeading
        ? labelWidth + AlgShapes.iconSm + _leadingGap
        : labelWidth;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final palette = _isFilling
        ? (
            background: colors.primaryFillTrack,
            foreground: colors.onPrimary,
            border: null,
            glow: null,
          )
        : _paletteOf(colors, variant, isOff: _isOff);
    final borderRadius = BorderRadius.circular(AlgShapes.radiusPill);
    final borderColor = palette.border;
    final glowColor = palette.glow;
    final foreground = palette.foreground;

    // MergeSemantics — иначе скринридер читает три отдельных узла: текст,
    // нажатие от InkWell и признак доступности. Подпись даёт сам текст кнопки,
    // повторять её в Semantics нельзя — прочитается дважды.
    final button = MergeSemantics(
      child: Semantics(
        button: true,
        enabled: !_isOff,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: borderRadius,
            border: borderColor == null ? null : Border.all(color: borderColor),
            boxShadow: glowColor == null
                ? null
                : <BoxShadow>[
                    BoxShadow(color: glowColor, blurRadius: _glowBlur),
                  ],
          ),
          child: _isFilling
              ? ClipRRect(
                  borderRadius: borderRadius,
                  // `passthrough`: поверхность кнопки получает констрейнты
                  // родителя, а не свободные, — иначе подпись съезжает влево.
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: <Widget>[
                      Positioned.fill(
                        child: _FillBar(
                          fill: fill,
                          color: colors.primaryFillBar,
                          glow: colors.primaryFillGlow,
                        ),
                      ),
                      _Surface(button: this, foreground: foreground),
                    ],
                  ),
                )
              : _Surface(button: this, foreground: foreground),
        ),
      ),
    );

    // `expanded` — это именно ширина: без неё кнопка сжимается по тексту
    // и в колонке экрана выглядит случайной.
    final sized = expanded
        ? SizedBox(width: double.infinity, child: button)
        : IntrinsicWidth(child: button);

    return _MinTouch(
      height: size.height,
      onTap: _isOff ? null : onTap,
      child: sized,
    );
  }

  /// Цвета варианта. Выключенная кнопка первична: пока действие недоступно,
  /// смысл варианта не важен, важно, что нажимать нечего.
  static _ButtonPalette _paletteOf(
    AlgColors colors,
    ButtonVariant variant, {
    required bool isOff,
  }) {
    if (isOff) {
      return switch (variant) {
        // Единственное выключенное состояние, нарисованное в ките:
        // нейтральная плашка с рамкой, а не бледная копия бренд-цвета.
        //
        // Ролей спеки (`surfaceAlt` / `textMuted` / `borderStrong`) в палитре
        // кита нет — берём токены, совпадающие с ними по значению. Роли
        // при этом чужие: `hairline` — разделитель (он же `dividerColor`
        // темы), `outlineVariant` — слабая граница карточек. Поменяют их —
        // молча поедет и кнопка; лечится своим токеном в `AlgColors`.
        ButtonVariant.primaryGlow || ButtonVariant.primary => (
          background: colors.hairline, // surfaceAlt: #EDEBE7 / #2A2A29
          foreground: colors.onSurfaceMuted, // textMuted: #6B6E75 / #8E909A
          border: colors.outlineVariant, // borderStrong: .07 / .08
          glow: null,
        ),
        // Остальные варианты в ките не нарисованы: гасим по общему правилу —
        // заливка снимается, текст и граница уходят в приглушённые роли.
        ButtonVariant.secondary || ButtonVariant.destructive => (
          background: null,
          foreground: colors.onSurfaceDisabled,
          border: colors.outlineVariant,
          glow: null,
        ),
        ButtonVariant.text => (
          background: null,
          foreground: colors.onSurfaceDisabled,
          border: null,
          glow: null,
        ),
      };
    }

    return switch (variant) {
      ButtonVariant.primaryGlow => (
        background: colors.primary,
        foreground: colors.onPrimary,
        border: null,
        glow: colors.primary.withValues(alpha: _glowAlpha),
      ),
      ButtonVariant.primary => (
        background: colors.primary,
        foreground: colors.onPrimary,
        border: null,
        glow: null,
      ),
      ButtonVariant.secondary => (
        background: null,
        foreground: colors.onSurfaceVariant,
        border: colors.outline,
        glow: null,
      ),
      ButtonVariant.destructive => (
        background: colors.tintOf(colors.error),
        foreground: colors.error,
        border: colors.borderOf(colors.error),
        glow: null,
      ),
      ButtonVariant.text => (
        background: null,
        foreground: colors.onSurfaceMuted,
        border: null,
        glow: null,
      ),
    };
  }
}

/// Кнопка ниже [AlgShapes.minTouch] (`sm46`) остаётся своей высоты на вид,
/// а зона нажатия добирается до 48 прозрачными полями сверху и снизу —
/// как у `IconCircleButton`. Нажатие по самой кнопке забирает её `InkWell`
/// (он глубже в дереве), поля ловит внешний детектор; скринридеру он
/// не виден — кнопку описывает её собственный `Semantics`.
class _MinTouch extends StatelessWidget {
  const _MinTouch({
    required this.height,
    required this.onTap,
    required this.child,
  });

  final double height;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gap = (AlgShapes.minTouch - height) / 2;
    if (gap <= 0) return child;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: gap),
        child: child,
      ),
    );
  }
}

typedef _ButtonPalette = ({
  Color? background,
  Color foreground,
  Color? border,
  Color? glow,
});

/// Нажимаемая поверхность кнопки: высота, поля и содержимое.
class _Surface extends StatelessWidget {
  const _Surface({required this.button, required this.foreground});

  final AppButton button;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AlgShapes.radiusPill);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: button._isOff ? null : button.onTap,
        borderRadius: borderRadius,
        child: SizedBox(
          height: button.size.height,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: button.expanded
                  ? 0
                  : button.variant == ButtonVariant.text
                  ? AppButton._textContentPadding
                  : AppButton._contentPadding,
            ),
            child: _Content(
              label: button.label,
              style: (button.labelStyle ?? button.size.textStyle).copyWith(
                color: foreground,
              ),
              foreground: foreground,
              leading: button.leading,
              isSpinning: button.isLoading || button.isBusy,
            ),
          ),
        ),
      ),
    );
  }
}

/// Полоса заливки: растёт от начала строки, свечение режет скругление кнопки.
class _FillBar extends StatefulWidget {
  const _FillBar({required this.fill, required this.color, required this.glow});

  final ButtonFill fill;
  final Color color;
  final Color glow;

  @override
  State<_FillBar> createState() => _FillBarState();
}

class _FillBarState extends State<_FillBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(vsync: this);

  /// Первая фаза, пока она идёт: вторая дожидается её конца.
  TickerFuture? _run;

  bool _isStarted = false;

  /// Настройку доступности читаем из контекста — в `initState` его ещё нет.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isStarted) return;
    _isStarted = true;

    _follow();
  }

  @override
  void didUpdateWidget(_FillBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fill != widget.fill) _follow();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  /// Ведёт полосу к фазе [_FillBar.fill]. При «уменьшить движение» полоса
  /// встаёт на место без анимации — прогресс виден, движения нет.
  void _follow() {
    final fill = widget.fill;

    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = switch (fill) {
        ButtonFill.none => 0,
        ButtonFill.running => AppButton.fillRunExtent,
        ButtonFill.completing => 1,
      };

      return;
    }

    switch (fill) {
      case ButtonFill.none:
        _progress.value = 0;
      case ButtonFill.running:
        if (!_progress.isAnimating) unawaited(_startRun());
      case ButtonFill.completing:
        if (_progress.value >= AppButton.fillRunExtent) {
          _complete();

          return;
        }

        // Первую фазу не обрываем: дорисовываем и только потом дотягиваем.
        final run = _progress.isAnimating ? _run : null;

        (run ?? _startRun()).whenCompleteOrCancel(_complete);
    }
  }

  TickerFuture _startRun() => _run = _progress.animateTo(
    AppButton.fillRunExtent,
    duration: AppButton.fillRunDuration,
    curve: AppButton.fillRunCurve,
  );

  void _complete() {
    if (!mounted || widget.fill != ButtonFill.completing) return;

    unawaited(
      _progress.animateTo(
        1,
        duration: AppButton.fillCompleteDuration,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final glow = widget.glow;

    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) => FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: _progress.value,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.color,
            boxShadow: glow.a == 0
                ? null
                : <BoxShadow>[
                    BoxShadow(color: glow, blurRadius: AppButton._glowBlur),
                  ],
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.label,
    required this.style,
    required this.foreground,
    required this.leading,
    required this.isSpinning,
  });

  final String label;
  final TextStyle style;
  final Color foreground;
  final IconData? leading;

  /// Спиннер вместо иконки — и когда кнопка ждёт ответа, и когда в фоне
  /// считается её надпись.
  final bool isSpinning;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      if (isSpinning)
        Spinner(color: foreground)
      else if (leading != null)
        Icon(leading, size: AlgShapes.iconSm, color: foreground),
      if (isSpinning || leading != null)
        const SizedBox(width: AppButton._leadingGap),
      Flexible(
        child: Text(
          label,
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ),
    ],
  );
}
