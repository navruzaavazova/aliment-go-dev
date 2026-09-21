import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Заглушка списка дел S2 — корневой экран после старта: граф должен куда-то
/// вести, а фичи `cases` ещё нет.
///
/// Единственное действие ведёт в анкету и упирается в `AuthGuard`: гость
/// попадает на вход, вошедший — на шаг анкеты, где остановился. Тексты
/// черновые.
// TODO(Javoh): удалить вместе с приходом фичи `cases`; роут `/cases`
// и его место в графе остаются.
class CasesStubScreen extends StatelessWidget {
  const CasesStubScreen({required this.onFillIntake, super.key});

  final VoidCallback onFillIntake;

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
              title: locale.stubCasesTitle,
              text: locale.stubCasesText,
              actionLabel: locale.stubCasesAction,
              onAction: onFillIntake,
            ),
          ),
        ),
      ),
    );
  }
}
