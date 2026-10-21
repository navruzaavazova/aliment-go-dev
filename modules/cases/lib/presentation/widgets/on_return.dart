import 'package:flutter/widgets.dart';

/// Зовёт [onReturn], когда экран снова наверху: экран поверх него сняли.
///
/// Через анимацию маршрута, а не роутер: auto_route о снятии страницы
/// «назад» слушателей не оповещает. Анимация экрана поверх вернулась
/// в `dismissed` — он ушёл; так ловятся и «назад», и замена стека над
/// экраном (S5 → S6 → S8). Образец — заглушка S2 до AG-0029.
class OnReturn extends StatefulWidget {
  const OnReturn({required this.onReturn, required this.child, super.key});

  final VoidCallback onReturn;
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
    if (status == AnimationStatus.dismissed) widget.onReturn();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
