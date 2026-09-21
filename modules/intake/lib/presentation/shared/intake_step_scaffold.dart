import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:ui_kit/ui_kit.dart';

/// Каркас шага анкеты (SPEC §3): `ScreenHeader back` с прогрессом
/// и «Анкета · шаг N из 5», скролл одной колонкой, липкая панель с одной
/// кнопкой `primaryGlow lg54`.
///
/// Панель — последним элементом `Column`, чтобы ехать над клавиатурой
/// (design.md §3). Кнопка активна всегда, кроме сохранения (SPEC §4):
/// запрет нажать прячет причину.
class IntakeStepScaffold extends StatelessWidget {
  const IntakeStepScaffold({
    required this.step,
    required this.title,
    required this.onBack,
    required this.actionLabel,
    required this.onAction,
    required this.isSaving,
    required this.children,
    super.key,
  });

  final IntakeStep step;
  final String title;
  final VoidCallback onBack;

  /// «Дальше»; на S4.5 — «Ничего не подавали — к ситуации».
  final String actionLabel;
  final VoidCallback onAction;

  /// Черновик пишется: кнопка крутится и не нажимается.
  final bool isSaving;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SafeArea(
          bottom: false,
          child: ScreenHeader(
            title: title,
            subtitle: context.locale.intakeStepSubtitle(
              step.number,
              IntakeStep.count,
            ),
            progress: step.progress,
            onLeadingTap: onBack,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: AlgLayout.scrollPadding.copyWith(
              bottom: AlgLayout.screenGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children.divider(
                const SizedBox(height: AlgLayout.screenGap),
              ),
            ),
          ),
        ),
        StickyActionBar(
          action: AppButton(
            label: actionLabel,
            onTap: onAction,
            variant: ButtonVariant.primaryGlow,
            isLoading: isSaving,
          ),
        ),
      ],
    ),
  );
}
