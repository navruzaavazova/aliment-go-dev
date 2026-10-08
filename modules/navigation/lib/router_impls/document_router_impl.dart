import 'package:auto_route/auto_route.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';

/// Выходы с S9: назад на S8 с флагом изменений — по нему S8 перечитывает
/// план (D61).
class DocumentRouterImpl implements DocumentRouter {
  const DocumentRouterImpl();

  /// `pop`, а не `maybePop`: у S9 `PopScope(canPop: false)`, и `maybePop`
  /// снова спросил бы экран — «назад» по кругу. Решение о выходе уже
  /// принял блок (во время сборки он «назад» не пускает).
  @override
  void back(BuildContext context, {required bool changed}) =>
      context.router.pop<bool>(changed);
}
