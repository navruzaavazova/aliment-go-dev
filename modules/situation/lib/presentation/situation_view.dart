import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/situation_limits.dart';
import 'package:situation/presentation/bloc/situation_bloc.dart';
import 'package:situation/router/situation_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S5 (SPEC модуля 04 §3): шапка «Опишите ситуацию» · «Дело · …»,
/// подсказка, поле со счётчиком, «Прошлая ситуация» под пустым полем, чипсы
/// с переносом и липкая панель «Разобрать ситуацию» со строкой приватности.
///
/// Панель — последним элементом `Column`: едет над клавиатурой, строка
/// приватности клавиатурой не закрывается (design.md §3). Контроллер поля
/// живёт здесь: блок держит значение для правил, текст поля — забота экрана.
class SituationView extends StatefulWidget {
  const SituationView({
    required this.router,
    required this.caseTitle,
    super.key,
  });

  final SituationRouter router;

  /// Имя дела для подзаголовка «Дело · …».
  final String caseTitle;

  @override
  State<SituationView> createState() => _SituationViewState();
}

class _SituationViewState extends State<SituationView>
    with AddEventStateful<SituationView, SituationBloc, SituationEvent> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _onCommand(BuildContext context, SituationCommand command) {
    final router = widget.router;

    switch (command) {
      case SituationSetTextCommand(:final text):
        _text.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      case SituationOpenTurnCommand(:final caseId, :final turnId):
        router.openTurn(context, caseId: caseId, turnId: turnId);
      case SituationShowAccountWallCommand():
        unawaited(router.showAccountWall(context));
      case SituationNoConnectionCommand():
        Toast(
          icon: AlgIcons.cloudOff,
          text: context.locale.commonNoConnection,
        ).show(context);
      case SituationSomethingWentWrongCommand():
        Toast(
          icon: AlgIcons.error,
          text: context.locale.commonSomethingWentWrong,
        ).show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<SituationBloc, SituationCommand>(
      listener: _onCommand,
      child: BlocBuilder<SituationBloc, SituationState>(
        builder: (context, state) => Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: ScreenHeader(
                  title: locale.situationTitle,
                  subtitle: locale.situationCaseSubtitle(widget.caseTitle),
                  onLeadingTap: () => widget.router.goBack(context),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: AlgLayout.scrollPadding.copyWith(
                    bottom: AlgLayout.screenGap,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        locale.situationPrompt,
                        style: AlgTypography.secondary.copyWith(
                          color: context.alg.onSurfaceVariant,
                        ),
                      ),
                      AppTextArea(
                        controller: _text,
                        maxLength: SituationLimits.maxLength,
                        counterLabel: locale.situationHintsLabel,
                        helperText: state.showsShortHint
                            ? locale.situationShortText
                            : null,
                        readOnly: state.isSubmitting,
                        onChanged: (text) =>
                            add(SituationTextChangedEvent(text)),
                      ),
                      if (state.showsPrevious)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: AppButton(
                            label: locale.situationPrevious,
                            onTap: () =>
                                add(const SituationPreviousInsertedEvent()),
                            variant: ButtonVariant.secondary,
                            size: ButtonSize.md50,
                            leading: AlgIcons.history,
                            expanded: false,
                          ),
                        ),
                      _Hints(
                        selected: state.hints,
                        onToggle: state.isSubmitting
                            ? null
                            : (hint) => add(SituationHintToggledEvent(hint)),
                      ),
                    ].divider(const SizedBox(height: AlgLayout.screenGap)),
                  ),
                ),
              ),
              StickyActionBar(
                action: AppButton(
                  label: locale.situationSubmit,
                  onTap: () => add(const SituationSubmittedEvent()),
                  variant: ButtonVariant.primaryGlow,
                  leading: AlgIcons.bolt,
                  isEnabled: state.canSubmit,
                  isLoading: state.isSubmitting,
                ),
                caption: locale.situationPrivacy,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Чипсы ситуации с переносом по строкам. Тач-зону 48 держит сам чип
/// фильтра, ряды стоят вплотную по зонам.
class _Hints extends StatelessWidget {
  const _Hints({required this.selected, required this.onToggle});

  final Set<SituationHint> selected;

  /// `null` — запрос в полёте, чипсы не нажимаются.
  final ValueChanged<SituationHint>? onToggle;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final toggle = onToggle;

    return Wrap(
      spacing: _gap,
      children: <Widget>[
        for (final hint in SituationHint.values)
          FilterPill(
            label: situationHintLabel(locale, hint),
            selected: selected.contains(hint),
            onTap: toggle == null ? null : () => toggle(hint),
          ),
      ],
    );
  }
}

/// Подпись чипсы на экране — из словаря. Совпадает с формулировкой для
/// модели [SituationHint.phrase]; расхождение ловит тест.
String situationHintLabel(AppLocalizations locale, SituationHint hint) =>
    switch (hint) {
      SituationHint.bailiffInactive => locale.situationHintBailiffInactive,
      SituationHint.hidesIncome => locale.situationHintHidesIncome,
      SituationHint.debtorHiding => locale.situationHintDebtorHiding,
      SituationHint.notInitiated => locale.situationHintNotInitiated,
      SituationHint.proceedingsClosed => locale.situationHintProceedingsClosed,
    };
