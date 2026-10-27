import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Чем закончилось действие. В alimentgo — только `neutral` (SPEC §4).
enum ToastTone {
  /// Получилось: «Дело завершено», «Дело снова в работе» (AG-0031).
  success,

  /// Не получилось: «Не удалось сохранить название · Повторить» (AG-0031).
  error,

  /// Сообщение без оценки: офлайн-уведомление, подсказка о безобидном
  /// действии. Красная плашка на такое сообщение врёт пользователю.
  neutral,
}

/// Где показывается тост.
enum ToastPosition {
  /// Под безопасной зоной сверху — поведение по умолчанию.
  top,

  /// Над нижним краем: сообщение о действии, которое пользователь сделал
  /// внизу экрана (системный «назад», нижняя навигация).
  bottom,
}

/// Короткое сообщение поверх экрана.
///
/// Фон непрозрачный, в отличие от `InfoBanner`: тост живёт над скроллящимся
/// содержимым, и просвечивающий текст под ним нечитаем. Смысл несут иконка
/// и цвет границы, а не заливка.
///
/// Как виджет — сама плашка (галерея, снимки, свои раскладки). Показ поверх
/// экрана — `Toast(…).show(context)`: по умолчанию сверху под безопасной
/// зоной, с автоскрытием; новый тост сменяет предыдущий, а не встаёт
/// в очередь. Позиция, срок показа и занятый низ экрана — параметры показа,
/// а не поля плашки: снимки и галерея рисуют её саму.
class Toast extends StatelessWidget {
  const Toast({
    required this.icon,
    required this.text,
    this.tone = ToastTone.neutral,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Сколько тост висит на экране до автоскрытия.
  static const Duration displayDuration = Duration(seconds: 3);

  /// Появление и уход: фейд со сдвигом от того края, у которого тост стоит.
  /// При «уменьшить движение» тост появляется и уходит сразу.
  static const Duration _motion = Duration(milliseconds: 200);
  static const double _slideOffset = 0.3;

  static const double _radius = 14;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 13,
  );

  /// Поля тоста от боковых краёв экрана.
  static const double sidePadding = 16;

  /// Зазор до нижнего края: до панели навигации, а без неё — до безопасной зоны.
  static const double bottomGap = 12;

  static const double _gap = 12;
  static const double _iconSize = 19;

  /// Тень отделяет тост от содержимого — в ките это единственная мягкая тень.
  /// Цвет и плотность берутся из токена `shadow`: он уже разный в двух темах.
  static const double _shadowBlur = 24;
  static const Offset _shadowOffset = Offset(0, 8);

  /// Текущий показанный тост: один на приложение, следующий снимает его.
  static _ToastEntry? _current;

  /// Снять показанный тост, как если бы истекло время: экран, к которому
  /// относилось его действие, закрыт (AG-0031: «Отменить» — только на S2).
  static void dismissCurrent() => _current?.dismiss();

  final IconData icon;
  final String text;
  final ToastTone tone;

  /// Подпись действия: «Повторить».
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Показывает этот тост поверх экрана в корневом `Overlay` и убирает его
  /// через [duration]. Предыдущий тост, если ещё висит, снимается сразу.
  ///
  /// Тап по действию тоже закрывает тост: действие — это ответ на сообщение,
  /// после ответа сообщению висеть незачем.
  ///
  /// [position] снизу нужен там, где пользователь смотрит вниз экрана;
  /// [bottomOffset] — что уже занято внизу (липкая панель). Безопасную зону
  /// тост учитывает сам: панель её включает, поэтому берётся большее из двух,
  /// а не сумма.
  ///
  /// [onDismissed] — тост ушёл, а действие так и не нажали: истекло время,
  /// его вытеснил следующий тост или оверлей сняли вместе с экраном.
  /// На этом держится «Отменить» (AG-0031): закрылся тост — удаление уходит.
  void show(
    BuildContext context, {
    ToastPosition position = ToastPosition.top,
    Duration duration = displayDuration,
    double bottomOffset = 0,
    VoidCallback? onDismissed,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);

    _current?.dismiss();

    var isActed = false;
    late final _ToastEntry entry;
    entry = _ToastEntry(
      overlay: overlay,
      builder: (dismiss) =>
          _withDismissingAction(dismiss, onActed: () => isActed = true),
      placement: _ToastPlacement(
        position: position,
        duration: duration,
        bottomOffset: bottomOffset,
      ),
      onRemoved: () {
        if (identical(_current, entry)) _current = null;
        if (!isActed) onDismissed?.call();
      },
    );
    _current = entry..insert();
  }

  /// Та же плашка, но действие после себя закрывает тост.
  Toast _withDismissingAction(
    VoidCallback dismiss, {
    required VoidCallback onActed,
  }) {
    final action = onAction;
    if (action == null) return this;

    return Toast(
      icon: icon,
      text: text,
      tone: tone,
      actionLabel: actionLabel,
      onAction: () {
        onActed();
        action();
        dismiss();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    // У смысловых тонов граница — тон сообщения; у нейтрального смысла нет,
    // и граница остаётся обычной линией кита.
    final (Color toneColor, Color borderColor) = switch (tone) {
      ToastTone.success => (colors.success, colors.borderOf(colors.success)),
      ToastTone.error => (colors.error, colors.borderOf(colors.error)),
      ToastTone.neutral => (colors.onSurfaceMuted, colors.outline),
    };
    final label = actionLabel;

    // `liveRegion` — тост вставляется в `Overlay` без фокуса, и без флага
    // TalkBack и VoiceOver его не объявляют. А это единственный канал
    // офлайн-уведомления (SPEC §6).
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.containerLow,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: borderColor),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.shadow,
              blurRadius: _shadowBlur,
              offset: _shadowOffset,
            ),
          ],
        ),
        child: Padding(
          padding: _padding,
          child: Row(
            children: <Widget>[
              Icon(icon, size: _iconSize, color: toneColor),
              const SizedBox(width: _gap),
              Expanded(
                child: Text(
                  text,
                  style: AlgTypography.chip.copyWith(color: colors.onSurface),
                ),
              ),
              if (label != null) ...<Widget>[
                const SizedBox(width: _gap),
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: onAction,
                    behavior: HitTestBehavior.opaque,
                    // Подпись действия короткая, а нажимают её на ходу: зона
                    // растягивается до минимальной по высоте и ширине.
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: AlgShapes.minTouch,
                        minHeight: AlgShapes.minTouch,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          label,
                          style: AlgTypography.caps.copyWith(
                            color: colors.accentText,
                          ),
                        ),
                      ),
                    ),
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

/// Запись тоста в `Overlay`: вставка, автоскрытие, снятие.
///
/// Анимацию ведёт виджет [_ToastOverlay]; запись только знает, как убрать
/// себя из оверлея, и делает это ровно один раз.
class _ToastEntry {
  _ToastEntry({
    required this.overlay,
    required this.builder,
    required this.placement,
    required this.onRemoved,
  });

  final OverlayState overlay;
  final Widget Function(VoidCallback dismiss) builder;
  final _ToastPlacement placement;
  final VoidCallback onRemoved;

  final GlobalKey<_ToastOverlayState> _key = GlobalKey<_ToastOverlayState>();
  OverlayEntry? _entry;

  void insert() {
    final entry = OverlayEntry(
      builder: (context) => _ToastOverlay(
        key: _key,
        placement: placement,
        onHidden: remove,
        onDisposed: _forget,
        child: builder(dismiss),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  /// Оверлей ушёл сам (смена корня приложения, конец теста): запись снимать
  /// уже не с чего, но помнить о ней как о текущей нельзя.
  void _forget() {
    if (_entry == null) return;

    _entry = null;
    onRemoved();
  }

  /// Уход с анимацией; если виджет ещё не смонтирован — снимаем сразу.
  void dismiss() {
    final state = _key.currentState;
    if (state == null) {
      remove();
    } else {
      state.hide();
    }
  }

  void remove() {
    final entry = _entry;
    if (entry == null) return;

    _entry = null;
    entry.remove();
    onRemoved();
  }
}

/// Где и как долго висит тост — параметры показа, собранные в одно место,
/// чтобы не таскать три поля через запись оверлея.
class _ToastPlacement {
  const _ToastPlacement({
    required this.position,
    required this.duration,
    required this.bottomOffset,
  });

  final ToastPosition position;
  final Duration duration;

  /// Что уже занято внизу экрана поверх безопасной зоны: липкая панель.
  final double bottomOffset;
}

/// Плашка тоста в оверлее: у своего края экрана, с полями экрана,
/// появляется фейдом со сдвигом и сама уходит через `_ToastPlacement.duration`.
class _ToastOverlay extends StatefulWidget {
  const _ToastOverlay({
    required this.child,
    required this.placement,
    required this.onHidden,
    required this.onDisposed,
    super.key,
  });

  final Widget child;
  final _ToastPlacement placement;

  /// Анимация ухода отыграна — пора снимать запись.
  final VoidCallback onHidden;

  /// Виджет размонтирован (в том числе вместе с оверлеем).
  final VoidCallback onDisposed;

  @override
  State<_ToastOverlay> createState() => _ToastOverlayState();
}

class _ToastOverlayState extends State<_ToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Toast._motion,
    reverseDuration: Toast._motion,
  );

  Timer? _hideTimer;
  bool _isHiding = false;
  bool _isShown = false;

  @override
  void initState() {
    super.initState();
    _hideTimer = Timer(widget.placement.duration, hide);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Настройку доступности читаем из контекста — в `initState` его ещё нет.
    // Появление запускается здесь же, а не в `initState`: иначе оно успело бы
    // начаться с полной длительностью и «без движения» не вышло бы.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Toast._motion;
    _controller
      ..duration = duration
      ..reverseDuration = duration;

    if (_isShown) return;
    _isShown = true;
    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    widget.onDisposed();
    super.dispose();
  }

  /// Уход: обратная анимация, затем снятие записи. Повторный вызов
  /// (таймер и тап по действию одновременно) ничего не делает.
  void hide() {
    if (_isHiding) return;
    _isHiding = true;
    _hideTimer?.cancel();

    unawaited(_controller.reverse().then((_) => widget.onHidden()));
  }

  @override
  Widget build(BuildContext context) {
    final curved = _controller.drive(CurveTween(curve: Curves.easeOut));
    final isTop = widget.placement.position == ToastPosition.top;

    return Positioned(
      top: isTop
          ? MediaQuery.paddingOf(context).top + AlgShapes.screenPadding
          : null,
      // Панель нижней навигации безопасную зону уже включает: берём большее
      // из двух, иначе тост над панелью висел бы с двойным отступом.
      bottom: isTop
          ? null
          : Toast.bottomGap +
                math.max(
                  widget.placement.bottomOffset,
                  MediaQuery.viewPaddingOf(context).bottom,
                ),
      left: Toast.sidePadding,
      right: Toast.sidePadding,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: curved.drive(
            Tween<Offset>(
              // Тост въезжает от своего края: сверху — сверху, снизу — снизу.
              begin: Offset(
                0,
                isTop ? -Toast._slideOffset : Toast._slideOffset,
              ),
              end: Offset.zero,
            ),
          ),
          // Оверлей лежит вне `Scaffold`: `Material` нужен тексту и инку,
          // прозрачный — чтобы не перекрыть тень и скругление плашки.
          child: Material(type: MaterialType.transparency, child: widget.child),
        ),
      ),
    );
  }
}
