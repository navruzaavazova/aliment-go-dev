import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:turn/presentation/bloc/turn_bloc.dart';
import 'package:turn/router/turn_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S6 (SPEC модуля 04 §5) — три состояния на одном каркасе:
/// ожидание (скелет плана и подпись), «дольше обычного» (заголовок, текст
/// и два действия) и ошибка хода (`EmptyState offline`).
///
/// Стадий разбора и `StepProgress` на экране нет: подписей под `stage`
/// не существует (⏳ Q33). Тексты ошибок пока одни на все причины (⏳ Q34).
class TurnView extends StatefulWidget {
  const TurnView({required this.router, super.key});

  final TurnRouter router;

  @override
  State<TurnView> createState() => _TurnViewState();
}

class _TurnViewState extends State<TurnView>
    with AddEventStateful<TurnView, TurnBloc, TurnEvent> {
  /// Свернули приложение — поллинг на паузу; вернулись — запрос сразу.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onLifecycle(AppLifecycleState lifecycle) {
    switch (lifecycle) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        add(const TurnPaused());
      case AppLifecycleState.resumed:
        add(const TurnResumed());
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _onCommand(BuildContext context, TurnCommand command) {
    final router = widget.router;

    switch (command) {
      case TurnOpenResultCommand(:final turnId, :final status):
        router.openResult(context, turnId: turnId, status: status);
      case TurnOpenCaseCommand():
        router.openCase(context);
      case TurnCaseArchivedCommand():
        Toast(
          icon: AlgIcons.error,
          tone: ToastTone.error,
          text: context.locale.commonCaseArchivedElsewhere,
        ).show(context);
        router.openCase(context);
      case TurnNoConnectionCommand():
        Toast(
          icon: AlgIcons.cloudOff,
          text: context.locale.commonNoConnection,
        ).show(context);
      case TurnSomethingWentWrongCommand():
        Toast(
          icon: AlgIcons.error,
          text: context.locale.commonSomethingWentWrong,
        ).show(context);
    }
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<TurnBloc, TurnCommand>(
        listener: _onCommand,
        child: BlocBuilder<TurnBloc, TurnState>(
          builder: (context, state) => PopScope(
            // Системная «назад» ход не отменяет: он идёт дальше, а человек
            // возвращается к делу.
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) add(const TurnBackToCaseTapped());
            },
            child: Scaffold(
              body: SafeArea(
                child: state.hasError
                    ? _TurnError(state: state, onEvent: add)
                    : _TurnWaiting(state: state, onEvent: add),
              ),
            ),
          ),
        ),
      );
}

/// Ожидание и «дольше обычного»: разница — заголовок с текстом и два
/// действия сверху «Отменить».
class _TurnWaiting extends StatelessWidget {
  const _TurnWaiting({required this.state, required this.onEvent});

  static const double _textGap = 10;
  static const double _actionGap = 12;

  final TurnState state;
  final ValueChanged<TurnEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final colors = context.alg;

    return Column(
      children: <Widget>[
        Expanded(
          // Содержимое по центру экрана (SPEC §5), но с прокруткой: при
          // крупном шрифте и на низком экране оно перестаёт помещаться.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: AlgLayout.scrollPadding,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (state.isSlow) ...<Widget>[
                      Text(
                        locale.turnSlowTitle,
                        style: AlgTypography.display.copyWith(
                          color: colors.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: _textGap),
                      Text(
                        locale.turnSlowText,
                        style: AlgTypography.secondary.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AlgLayout.screenGap),
                    ],
                    const PlanSkeleton(),
                    const SizedBox(height: AlgLayout.screenGap),
                    Text(
                      locale.turnCaption,
                      style: AlgTypography.caption.copyWith(
                        color: colors.onSurfaceMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: AlgLayout.stickyBarPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (state.isSlow) ...<Widget>[
                AppButton(
                  label: locale.turnSlowWait,
                  onTap: () => onEvent(const TurnWaitTapped()),
                  isEnabled: !state.isBusy,
                ),
                const SizedBox(height: _actionGap),
                AppButton(
                  label: locale.turnSlowRetryNow,
                  onTap: () => onEvent(const TurnRetryNowTapped()),
                  variant: ButtonVariant.secondary,
                  isEnabled: !state.isBusy,
                  isLoading: state.isBusy,
                ),
                const SizedBox(height: _actionGap),
              ],
              AppButton(
                label: locale.turnCancel,
                onTap: () => onEvent(const TurnCancelTapped()),
                variant: ButtonVariant.text,
                size: ButtonSize.sm46,
                isEnabled: !state.isBusy,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ошибка хода: один текст на все причины (⏳ Q34). «Повторить» нет, когда
/// повторять нечего — хода или дела больше нет.
class _TurnError extends StatelessWidget {
  const _TurnError({required this.state, required this.onEvent});

  static const double _footerGap = 12;

  final TurnState state;
  final ValueChanged<TurnEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final canRetry = state.canRetry;

    return Column(
      children: <Widget>[
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: EmptyState(
                illustration: EmptyKind.offline,
                title: locale.turnErrorTitle,
                text: locale.turnErrorText,
                actionLabel: canRetry
                    ? locale.commonRetry
                    : locale.turnBackToCase,
                onAction: () => onEvent(
                  canRetry
                      ? const TurnRetryTapped()
                      : const TurnBackToCaseTapped(),
                ),
                secondaryLabel: canRetry ? locale.turnBackToCase : null,
                onSecondary: canRetry
                    ? () => onEvent(const TurnBackToCaseTapped())
                    : null,
              ),
            ),
          ),
        ),
        Padding(
          padding: AlgLayout.stickyBarPadding.copyWith(top: _footerGap),
          child: Text(
            locale.turnErrorFooter,
            style: AlgTypography.caption.copyWith(
              color: context.alg.onSurfaceMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
