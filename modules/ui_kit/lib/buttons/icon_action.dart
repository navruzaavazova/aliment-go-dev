import 'package:flutter/widgets.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Иконка-действие без кружка и заливки: корзина в карточке ребёнка на S4.2.
///
/// На вид — только иконка [AlgShapes.iconSm] `onSurfaceMuted`, как в макете;
/// зона нажатия — [AlgShapes.minTouch]. Не `IconCircleButton`: у того кружок
/// 38 с заливкой и границей, а в строке карточки иконка стоит голой.
/// Подпись для скринридера обязательна — текста у действия нет.
class IconAction extends StatelessWidget {
  const IconAction({
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    super.key,
  });

  final IconData icon;

  /// `null` — действие выключено.
  final VoidCallback? onTap;

  /// Что делает действие: «Удалить ребёнка».
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final action = onTap;

    return Semantics(
      button: true,
      enabled: action != null,
      label: semanticLabel,
      // Иконку скринридеру не показываем, а нажатие отдаём сюда же: без
      // него `excludeSemantics` унёс бы и действие детектора.
      onTap: action,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: action,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.square(
          dimension: AlgShapes.minTouch,
          child: Center(
            child: Icon(
              icon,
              size: AlgShapes.iconSm,
              color: action == null
                  ? colors.onSurfaceDisabled
                  : colors.onSurfaceMuted,
            ),
          ),
        ),
      ),
    );
  }
}
