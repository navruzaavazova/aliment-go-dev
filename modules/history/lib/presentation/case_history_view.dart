import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:history/domain/history_timeline.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:history/presentation/widgets/history_item_row.dart';
import 'package:history/router/case_history_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S10 · Вся история (SPEC AG-0033 §2): шапка «История» · название дела,
/// лента по дням, новые сверху. Загрузка — спиннер; нет сети, `5xx` —
/// «Повторить»; `404` — «Дело не найдено». В черновике под лентой —
/// подпись (SPEC AG-0046 §3). Ходов разбора в ленте нет (D79). Только
/// чтение.
class CaseHistoryView extends StatefulWidget {
  const CaseHistoryView({required this.router, super.key});

  final CaseHistoryRouter router;

  @override
  State<CaseHistoryView> createState() => _CaseHistoryViewState();
}

class _CaseHistoryViewState extends State<CaseHistoryView>
    with AddEventStateful<CaseHistoryView, CaseHistoryBloc, CaseHistoryEvent> {
  void _onCommand(BuildContext context, CaseHistoryCommand command) {
    final router = widget.router;

    switch (command) {
      case CaseHistoryOpenPlanVersionCommand(
        :final version,
        :final currentTurnId,
      ):
        router.openPlanVersion(
          context,
          version: version,
          currentTurnId: currentTurnId,
        );
      case CaseHistoryOpenCurrentPlanCommand(:final turnId):
        router.openCurrentPlan(context, turnId: turnId);
      case CaseHistoryOpenDocumentCommand(:final templateId, :final place):
        router.openDocument(context, templateId: templateId, place: place);
      case CaseHistoryOpenSubmissionsCommand(:final caseTitle, :final turnId):
        router.openSubmissions(context, caseTitle: caseTitle, turnId: turnId);
      case CaseHistoryBackCommand():
        router.back(context);
      case CaseHistoryToCasesCommand():
        router.toCases(context);
    }
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<CaseHistoryBloc, CaseHistoryCommand>(
        listener: _onCommand,
        child: BlocBuilder<CaseHistoryBloc, CaseHistoryState>(
          builder: (context, state) => Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SafeArea(
                  bottom: false,
                  child: ScreenHeader(
                    title: context.locale.historyTitle,
                    subtitle: state.target.caseTitle,
                    onLeadingTap: () => add(const CaseHistoryBackTapped()),
                  ),
                ),
                Expanded(
                  child: switch (state.phase) {
                    CaseHistoryPhase.loading => Center(
                      child: Spinner(color: context.alg.primary),
                    ),
                    CaseHistoryPhase.error => _Error(
                      error: state.error ?? CaseHistoryError.server,
                      onEvent: add,
                    ),
                    CaseHistoryPhase.list => _Timeline(
                      state: state,
                      onEvent: add,
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
      );
}

/// Нет сети и `5xx` — «Повторить»; `404` — «К списку дел».
class _Error extends StatelessWidget {
  const _Error({required this.error, required this.onEvent});

  final CaseHistoryError error;
  final ValueChanged<CaseHistoryEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          child: switch (error) {
            CaseHistoryError.offline => EmptyState(
              illustration: EmptyKind.offline,
              title: locale.historyOfflineTitle,
              text: locale.historyOfflineText,
              actionLabel: locale.commonRetry,
              onAction: () => onEvent(const CaseHistoryRequested()),
            ),
            CaseHistoryError.server => EmptyState(
              illustration: EmptyKind.offline,
              title: locale.historyServerTitle,
              text: locale.historyServerText,
              actionLabel: locale.commonRetry,
              onAction: () => onEvent(const CaseHistoryRequested()),
            ),
            CaseHistoryError.notFound => EmptyState(
              title: locale.historyNotFoundTitle,
              text: locale.historyNotFoundText,
              actionLabel: locale.historyNotFoundAction,
              onAction: () => onEvent(const CaseHistoryToCasesTapped()),
            ),
          },
        ),
      ),
    );
  }
}

/// Дни ленты и подвал: догрузка, «Повторить» или подпись черновика.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.state, required this.onEvent});

  static const double _capsGap = 8;

  final CaseHistoryState state;
  final ValueChanged<CaseHistoryEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final days = state.days;
    final locale = Localizations.localeOf(context);
    // Год у дня — если он не год самого свежего события: от данных,
    // а не от часов устройства.
    final latestYear = days.firstOrNull?.date.year;

    return ListView.separated(
      padding: AlgLayout.scrollPadding,
      itemCount: days.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AlgLayout.screenGap),
      itemBuilder: (context, index) {
        if (index == days.length) {
          return _Footer(state: state, onEvent: onEvent);
        }

        final day = days[index];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SectionCaps(title: _dayTitle(day, latestYear, locale)),
            const SizedBox(height: _capsGap),
            HistoryEventGroup(
              rows: <Widget>[
                for (final item in day.items)
                  HistoryItemRow(item: item, state: state, onEvent: onEvent),
              ],
            ),
          ],
        );
      },
    );
  }

  /// «18 сентября»; другой год, чем у свежего события, — с годом.
  static String _dayTitle(HistoryDay day, int? latestYear, Locale locale) =>
      day.date.year == latestYear
      ? AppDateFormat.dayMonth(day.date, locale)
      : AppDateFormat.dayMonthYear(day.date, locale);
}

/// Конец ленты. Есть ещё страница — её запрос уходит, как только подвал
/// построен: `ListView` строит его, когда конец ленты подъезжает к экрану.
class _Footer extends StatefulWidget {
  const _Footer({required this.state, required this.onEvent});

  final CaseHistoryState state;
  final ValueChanged<CaseHistoryEvent> onEvent;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  @override
  void initState() {
    super.initState();
    _requestMore();
  }

  @override
  void didUpdateWidget(_Footer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Догрузилась страница, а подвал всё ещё на экране — следующая.
    if (oldWidget.state.nextCursor != widget.state.nextCursor) _requestMore();
  }

  void _requestMore() {
    final state = widget.state;
    if (!state.hasMore || state.more != CaseHistoryMore.idle) return;

    scheduleMicrotask(() => widget.onEvent(const CaseHistoryMoreRequested()));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final colors = context.alg;
    final locale = context.locale;

    if (state.isDraft) {
      return Text(
        locale.historyDraftNote,
        textAlign: TextAlign.center,
        style: AlgTypography.caption.copyWith(color: colors.onSurfaceMuted),
      );
    }

    return switch (state.more) {
      CaseHistoryMore.failed => Column(
        children: <Widget>[
          Text(
            locale.historyMoreFailed,
            textAlign: TextAlign.center,
            style: AlgTypography.caption.copyWith(color: colors.onSurfaceMuted),
          ),
          TextLink(
            label: locale.commonRetry,
            onTap: () => widget.onEvent(const CaseHistoryMoreRequested()),
          ),
        ],
      ),
      _ when state.hasMore => Center(child: Spinner(color: colors.primary)),
      _ => const SizedBox.shrink(),
    };
  }
}
