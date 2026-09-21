import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/stubs/situation_stub_screen.dart';

/// Враппер заглушки ситуации S5. Своего роутер-интерфейса у заглушки нет:
/// она временная и живёт в модуле навигации — переход задаётся здесь.
///
/// Под заглушкой лежит анкета на S4.5, поэтому «назад» — снятие экрана.
@RoutePage()
class SituationStubScreenWrapper extends StatelessWidget {
  const SituationStubScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => SituationStubScreen(
    onBackToIntake: () => unawaited(context.router.maybePop()),
  );
}
