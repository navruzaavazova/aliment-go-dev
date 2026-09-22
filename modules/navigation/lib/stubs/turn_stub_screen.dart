import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Заглушка ожидания S6 — куда ведёт S5 после запуска хода: граф должен
/// куда-то вести, а экрана ожидания ещё нет.
///
/// Выход обязателен: пустое состояние без действия — дефект. Действие —
/// на список дел, он лежит под заглушкой. Тексты черновые.
// TODO(AG-0013): удалить вместе с приходом S6; роут `/turn` и гвард
// на нём остаются.
class TurnStubScreen extends StatelessWidget {
  const TurnStubScreen({required this.onBackToCases, super.key});

  final VoidCallback onBackToCases;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Scaffold(
      body: SafeArea(
        // `EmptyState` — колонка по содержимому: голым он прилипает к верху
        // экрана. Скролл — на случай маленького экрана с крупным шрифтом.
        child: Center(
          child: SingleChildScrollView(
            child: EmptyState(
              title: locale.stubTurnTitle,
              text: locale.stubTurnText,
              actionLabel: locale.stubTurnAction,
              onAction: onBackToCases,
            ),
          ),
        ),
      ),
    );
  }
}
