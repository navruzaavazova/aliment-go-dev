import 'package:flutter/widgets.dart';

/// Зовёт [onReturn], когда экран снова наверху: экран поверх него сняли.
///
/// Через анимацию маршрута, а не роутер: auto_route о снятии страницы
/// «назад» слушателей не оповещает. Анимация экрана поверх вернулась
/// в `dismissed` — он ушёл; так ловятся и «назад», и замена стека над
/// экраном (S5 → S6 → S8). Пользователи — S2, S3 и профиль S11.
///
/// [onLeave] — экран накрыли другой страницей (S2 → S3). Диалоги и шиты —
/// не страницы: они экран не накрывают.
class OnReturn extends StatefulWidget {
  const OnReturn({
    required this.onReturn,
    required this.child,
    this.onLeave,
    super.key,
  });

  final VoidCallback onReturn;
  final VoidCallback? onLeave;
  final Widget child;

  @override
  State<OnReturn> createState() => _OnReturnState();
}

class _OnReturnState extends State<OnReturn> {
  Animation<double>? _covered;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final covered = ModalRoute.of(context)?.secondaryAnimation;
    if (covered == _covered) return;

    _covered?.removeStatusListener(_onCoveredStatus);
    _covered = covered?..addStatusListener(_onCoveredStatus);
  }

  @override
  void dispose() {
    _covered?.removeStatusListener(_onCoveredStatus);
    super.dispose();
  }

  void _onCoveredStatus(AnimationStatus status) {
    switch (status) {
      case AnimationStatus.dismissed:
        widget.onReturn();
      // Без анимаций переход сразу `completed`, с ними — сначала `forward`:
      // [onLeave] обязан быть идемпотентным.
      case AnimationStatus.forward || AnimationStatus.completed:
        widget.onLeave?.call();
      case AnimationStatus.reverse:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
