import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/di/intake_di_module.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/presentation/children/children_screen.dart';
import 'package:intake/presentation/debtor/debtor_screen.dart';
import 'package:intake/presentation/enforcement/enforcement_screen.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_action_label.dart';
import 'package:intake/presentation/flow/intake_motion.dart';
import 'package:intake/presentation/flow/intake_step_title.dart';
import 'package:intake/presentation/parties/parties_screen.dart';
import 'package:intake/presentation/shared/intake_step_activity.dart';
import 'package:intake/presentation/status/status_screen.dart';
import 'package:intake/presentation/submissions/submissions_screen.dart';
import 'package:intake/presentation/writ/writ_screen.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Оболочка анкеты (SPEC §3, D55): `ScreenHeader back` с прогрессом
/// и «Анкета · шаг N из M» по маршруту статуса (D73), тело шага, липкая панель с одной кнопкой
/// `primaryGlow lg54`.
///
/// Шапка и панель при смене шага не пересоздаются и не двигаются: меняются
/// заголовок, подпись кнопки и полоса прогресса, которая дорастает сама.
/// Тело шага уезжает — «Дальше» влево, «Назад» вправо; вход в анкету
/// и «уменьшить движение» — без анимации.
///
/// Панель — последним элементом `Column`, чтобы ехать над клавиатурой
/// (design.md §3). Кнопка активна всегда, кроме сохранения (SPEC §4):
/// запрет нажать прячет причину.
class IntakeFlowView extends StatelessWidget {
  const IntakeFlowView({required this.router, required this.module, super.key});

  final IntakeFlowRouter router;

  /// Скоуп анкеты — для экранов шагов: блоки шагов живут в нём.
  final IntakeDiModule module;

  void _onCommand(BuildContext context, IntakeFlowCommand command) {
    switch (command) {
      // Её слушает тело текущего шага (`IntakeStepChromeReporter`).
      case IntakeSubmitStepCommand():
        break;
      case IntakeOpenSituationCommand():
        router.openSituation(
          context,
          status: context.read<IntakeFlowBloc>().state.enforcementStatus,
        );
      case IntakeLeaveCommand():
        router.close(context);
      case IntakeCaseGoneCommand():
        unawaited(_leaveAsGone(context));
      case IntakeEditFailedCommand(:final isOffline, :final canRetry):
        final locale = context.locale;
        Toast(
          icon: isOffline ? AlgIcons.cloudOff : AlgIcons.error,
          text: isOffline
              ? locale.commonNoConnection
              : locale.commonSomethingWentWrong,
          actionLabel: canRetry ? locale.commonRetry : null,
          onAction: canRetry
              ? () => context.read<IntakeFlowBloc>().add(
                  const IntakeEditRetriedEvent(),
                )
              : null,
        ).show(context);
      // Завершили на другом устройстве (D70): тост и назад к делу —
      // правка не сохранилась.
      case IntakeEditCaseArchivedCommand():
        Toast(
          icon: AlgIcons.error,
          tone: ToastTone.error,
          text: context.locale.commonCaseArchivedElsewhere,
        ).show(context);
        router.close(context);
    }
  }

  Future<void> _leaveAsGone(BuildContext context) async {
    await router.showCaseGone(context);
    if (context.mounted) router.leaveToCases(context);
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<IntakeFlowBloc, IntakeFlowCommand>(
        listener: _onCommand,
        child: BlocConsumer<IntakeFlowBloc, IntakeFlowState>(
          listenWhen: (previous, current) => previous.step != current.step,
          // Клавиатура с ушедшего шага не должна дёргать панель
          // посреди перехода.
          listener: (_, _) => FocusManager.instance.primaryFocus?.unfocus(),
          builder: (context, state) => switch (state.status) {
            // Черновик читается — фон темы, как у пустого экрана; дело
            // готового дела грузится по сети — спиннер (D84).
            IntakeFlowStatus.opening => Scaffold(
              body: module.target is IntakeCaseEdit
                  ? Center(child: Spinner(color: context.alg.primary))
                  : null,
            ),
            IntakeFlowStatus.loadFailed => _LoadFailed(
              error: state.loadError ?? IntakeLoadError.server,
              onLeave: () => router.close(context),
            ),
            IntakeFlowStatus.opened || IntakeFlowStatus.caseGone => _Shell(
              state: state,
              body: _StepBody(
                step: state.step,
                module: module,
                router: router,
              ),
            ),
          },
        ),
      );
}

class _Shell extends StatelessWidget {
  const _Shell({required this.state, required this.body});

  final IntakeFlowState state;
  final Widget body;

  void _add(BuildContext context, IntakeFlowEvent event) =>
      context.read<IntakeFlowBloc>().add(event);

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final step = state.step;
    final route = state.route;

    // С первого шага «назад» закрывает анкету — пусть уходит сам роут; с остальных
    // шагов роут остаётся, «назад» ведёт на предыдущий шаг.
    return PopScope<Object?>(
      canPop: route.previous(step) == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _add(context, const IntakeBackRequestedEvent());
      },
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SafeArea(
              bottom: false,
              child: ScreenHeader(
                title: step.titleOf(locale, status: state.enforcementStatus),
                subtitle: locale.intakeStepSubtitle(
                  route.number(step),
                  route.count,
                ),
                progress: route.progress(step),
                onLeadingTap: () =>
                    _add(context, const IntakeBackRequestedEvent()),
              ),
            ),
            Expanded(
              child: _StepSwitcher(
                visit: state.visit,
                direction: state.direction,
                child: body,
              ),
            ),
            StickyActionBar(
              action: AppButton(
                label: state.chrome.action.labelOf(locale),
                onTap: () => _add(context, const IntakeActionTappedEvent()),
                variant: ButtonVariant.primaryGlow,
                isLoading: state.isBusy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Анкета готового дела: дело не загрузилось (D84) — шапка с «назад»
/// и «Повторить». Тексты — общие строки сети и сбоя.
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.error, required this.onLeave});

  final IntakeLoadError error;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: ScreenHeader(
              title: locale.intakeStatusTitle,
              onLeadingTap: onLeave,
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  illustration: EmptyKind.offline,
                  title: switch (error) {
                    IntakeLoadError.offline => locale.commonNoConnection,
                    IntakeLoadError.server => locale.commonSomethingWentWrong,
                  },
                  actionLabel: locale.commonRetry,
                  onAction: () => context.read<IntakeFlowBloc>().add(
                    const IntakeLoadRetriedEvent(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Тело шага со сдвигом: новое приходит с одной стороны, старое уходит
/// в другую. Быструю смену шагов переживает: ушедшие тела доезжают сами.
///
/// Уезжающее тело неактивно ([IntakeStepActivity]): нажатий не принимает,
/// кнопку оболочки не слушает и о ней не сообщает.
class _StepSwitcher extends StatelessWidget {
  const _StepSwitcher({
    required this.visit,
    required this.direction,
    required this.child,
  });

  final int visit;
  final IntakeStepDirection direction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isStill =
        direction == IntakeStepDirection.none ||
        MediaQuery.disableAnimationsOf(context);
    // Вперёд — новое справа, старое уходит влево; назад — зеркально.
    final side = direction == IntakeStepDirection.backward ? -1.0 : 1.0;

    return ClipRect(
      child: AnimatedSwitcher(
        // Длительность постоянная: контроллер тела берёт её, когда тело
        // появляется, и с ней же тело потом уходит. «Без движения» — ниже,
        // в самих переходах.
        duration: IntakeMotion.step,
        switchInCurve: IntakeMotion.curve,
        switchOutCurve: IntakeMotion.curve.flipped,
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: <Widget>[...previous, ?current],
        ),
        // Ушедшее тело анимация ведёт от 1 к 0: у него начало — дальняя
        // сторона, и к нулю оно туда и уезжает. Без движения ушедшее тело
        // прячется сразу, а новое стоит на месте. Обёртки одни и те же
        // в обоих случаях — иначе тело потеряло бы состояние.
        transitionBuilder: (body, animation) {
          final isIncoming = body.key == ValueKey<int>(visit);

          return IntakeStepActivity(
            isActive: isIncoming,
            child: IgnorePointer(
              ignoring: !isIncoming,
              child: Offstage(
                offstage: isStill && !isIncoming,
                child: SlideTransition(
                  position: isStill
                      ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
                      : Tween<Offset>(
                          begin: Offset(isIncoming ? side : -side, 0),
                          end: Offset.zero,
                        ).animate(animation),
                  child: body,
                ),
              ),
            ),
          );
        },
        child: KeyedSubtree(key: ValueKey<int>(visit), child: child),
      ),
    );
  }
}

/// Экран шага — тело в оболочке, со своим блоком в скоупе анкеты.
class _StepBody extends StatelessWidget {
  const _StepBody({
    required this.step,
    required this.module,
    required this.router,
  });

  final IntakeStep step;
  final IntakeDiModule module;

  /// Подачи шага S4.5 открываются поверх анкеты — роутером анкеты.
  final IntakeFlowRouter router;

  @override
  Widget build(BuildContext context) => switch (step) {
    IntakeStep.status => StatusScreen(router: router, module: module),
    IntakeStep.parties => PartiesScreen(module: module),
    IntakeStep.children => ChildrenScreen(module: module),
    IntakeStep.writ => WritScreen(module: module),
    IntakeStep.enforcement => EnforcementScreen(router: router, module: module),
    IntakeStep.debtor => DebtorScreen(module: module),
    IntakeStep.submissions => SubmissionsScreen(router: router, module: module),
  };
}
