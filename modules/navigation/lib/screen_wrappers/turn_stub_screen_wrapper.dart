import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/stubs/turn_stub_screen.dart';

/// Враппер заглушки ожидания S6. Своего роутер-интерфейса у заглушки нет:
/// она временная и живёт в модуле навигации — переход задаётся здесь.
///
/// [caseId] и [turnId] — ход, который S6 будет поллить (AG-0013); заглушка
/// их только принимает, чтобы S5 уже вёл туда, куда надо.
// TODO(AG-0013): заменить на враппер S6.
@RoutePage()
class TurnStubScreenWrapper extends StatelessWidget {
  const TurnStubScreenWrapper({
    required this.caseId,
    required this.turnId,
    super.key,
  });

  final String caseId;
  final String turnId;

  /// Под заглушкой — список дел (стек после запуска хода).
  @override
  Widget build(BuildContext context) => TurnStubScreen(
    onBackToCases: () => unawaited(context.router.maybePop()),
  );
}
