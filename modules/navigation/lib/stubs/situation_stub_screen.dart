import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Заглушка описания ситуации S5 — куда ведёт анкета после S4.5: граф
/// должен куда-то вести, а модуля «Ситуация» ещё нет.
///
/// Выход обязателен: пустое состояние без действия — дефект (SPEC §7,
/// правило 14). Действие возвращает на S4.5 — анкета под заглушкой жива.
/// Тексты черновые.
// TODO(AG-0010): удалить вместе с приходом модуля «Ситуация»; роут
// `/situation` и гвард на нём остаются.
class SituationStubScreen extends StatelessWidget {
  const SituationStubScreen({required this.onBackToIntake, super.key});

  final VoidCallback onBackToIntake;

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
              title: locale.stubSituationTitle,
              text: locale.stubSituationText,
              actionLabel: locale.stubSituationAction,
              onAction: onBackToIntake,
            ),
          ),
        ),
      ),
    );
  }
}
