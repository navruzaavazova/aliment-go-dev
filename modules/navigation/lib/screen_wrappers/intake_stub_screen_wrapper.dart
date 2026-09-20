import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/stubs/intake_stub_screen.dart';

/// Враппер заглушки анкеты S4.1 — защищённого роута графа.
///
/// Список дел всегда лежит под анкетой (и при заходе с S2, и после S1.4),
/// поэтому «К списку дел» — снятие экрана, а не новый роут.
@RoutePage()
class IntakeStubScreenWrapper extends StatelessWidget {
  const IntakeStubScreenWrapper({super.key});

  @override
  Widget build(BuildContext context) => IntakeStubScreen(
    onBackToCases: () => unawaited(context.router.maybePop()),
  );
}
