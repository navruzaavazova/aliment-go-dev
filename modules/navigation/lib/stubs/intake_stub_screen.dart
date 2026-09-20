import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Заглушка анкеты S4.1 — защищённый роут графа: на нём проверяется
/// `AuthGuard`, пока настоящих защищённых экранов нет.
///
/// Выход обязателен: пустое состояние без действия — дефект (SPEC §7,
/// правило 14). Тексты черновые.
// TODO(Javoh): удалить вместе с приходом фичи `intake`; роут `/intake`
// и гвард на нём остаются.
class IntakeStubScreen extends StatelessWidget {
  const IntakeStubScreen({required this.onBackToCases, super.key});

  final VoidCallback onBackToCases;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          title: locale.stubIntakeTitle,
          text: locale.stubIntakeText,
          actionLabel: locale.stubIntakeAction,
          onAction: onBackToCases,
        ),
      ),
    );
  }
}
