import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/icon_action.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Обвязка модального листа снизу: коробка `containerLow` со скруглённым
/// верхом и тенью, шапка с заголовком, пояснением и крестиком, тело
/// в прокрутке. Общая у `ActionSheet` и `OptionSheet`: листы в одном
/// приложении не должны расходиться ни радиусом, ни отступами.
///
/// Показ — [SheetFrame.show]: скрим на весь экран, тап по скриму, крестик
/// и системная «назад» закрывают с `null`.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    required this.title,
    required this.closeSemanticsLabel,
    required this.child,
    this.message,
    this.onClose,
    super.key,
  });

  static const EdgeInsets _headerPadding = EdgeInsets.only(
    left: 20,
    top: 20,
    right: 4,
  );

  /// Отступы тела листа — публичные: шит с собственным списком
  /// выравнивает содержимое по ним.
  static const EdgeInsets bodyPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  );
  static const double _messageGap = 4;

  /// Тень отделяет лист от скрима, как у `ConfirmDialog`.
  static const double _shadowBlur = 44;
  static const Offset _shadowOffset = Offset(0, -8);

  final String title;

  /// Пояснение под заголовком.
  final String? message;

  /// Крестик; при показе через [show] лист закрывается сам с `null`.
  final VoidCallback? onClose;

  /// Что делает крестик — для скринридера.
  final String closeSemanticsLabel;

  /// Тело листа под шапкой, в [bodyPadding].
  final Widget child;

  /// Показывает лист [builder] поверх приложения и ждёт, чем его закрыли:
  /// `null` — крестиком, тапом по скриму или системной «назад».
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget Function(BuildContext sheetContext) builder,
  }) => showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.alg.scrim,
    elevation: 0,
    builder: builder,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final text = message;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.containerLow,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AlgShapes.radiusSheet),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colors.sheetShadow,
              blurRadius: _shadowBlur,
              offset: _shadowOffset,
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: _headerPadding,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              style: AlgTypography.h1.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                            if (text != null) ...<Widget>[
                              const SizedBox(height: _messageGap),
                              Text(
                                text,
                                style: AlgTypography.secondary.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconAction(
                        icon: AlgIcons.close,
                        onTap: onClose,
                        semanticLabel: closeSemanticsLabel,
                      ),
                    ],
                  ),
                ),
                Padding(padding: bodyPadding, child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
