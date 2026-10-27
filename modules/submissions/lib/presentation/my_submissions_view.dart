import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:submissions/domain/entities/submission_item.dart';
import 'package:submissions/presentation/bloc/my_submissions_bloc.dart';
import 'package:submissions/presentation/widgets/submission_tile.dart';
import 'package:submissions/router/my_submissions_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// «Мои подачи» (SPEC AG-0023 §2): шапка «Мои подачи» · название дела,
/// вкладки Активные · С ответом · Все со счётчиками, карточки подач
/// и липкая «Отметить подачу». Состояния §2.1: загрузка — скелеты, нет
/// подач, пустая вкладка, нет сети, `5xx`, `404`. Кэша нет — «нет сети,
/// есть кэш» не бывает.
class MySubmissionsView extends StatefulWidget {
  const MySubmissionsView({required this.router, super.key});

  final MySubmissionsRouter router;

  @override
  State<MySubmissionsView> createState() => _MySubmissionsViewState();
}

class _MySubmissionsViewState extends State<MySubmissionsView>
    with
        AddEventStateful<
          MySubmissionsView,
          MySubmissionsBloc,
          MySubmissionsEvent
        > {
  /// Липкая панель: тосты встают над ней.
  final GlobalKey _actionsKey = GlobalKey();

  Future<void> _onCommand(
    BuildContext context,
    MySubmissionsCommand command,
  ) async {
    final router = widget.router;

    switch (command) {
      case MySubmissionsOpenExitCommand(:final templateId, :final step):
        final changed = await router.openExit(
          context,
          caseId: context.read<MySubmissionsBloc>().state.target.caseId,
          templateId: templateId,
          step: step,
        );
        if (mounted) add(MySubmissionsExitClosed(changed: changed));
      case MySubmissionsOpenEditCommand(:final request):
        final outcome = await router.editSubmission(context, request);
        if (mounted) add(MySubmissionsFormFinished(outcome));
      case MySubmissionsOpenMarkCommand(:final caseId):
        final outcome = await router.addSubmission(context, caseId: caseId);
        if (mounted) add(MySubmissionsFormFinished(outcome));
      case MySubmissionsDeletedToast():
        _showToast(
          context,
          Toast(
            icon: AlgIcons.checkCircle,
            tone: ToastTone.success,
            text: context.locale.submissionsDeletedToast,
          ),
        );
      case MySubmissionsGoneToast():
        _showToast(
          context,
          Toast(
            icon: AlgIcons.error,
            text: context.locale.submissionsGoneToast,
          ),
        );
      case MySubmissionsCloseCommand(:final changed):
        router.back(context, changed: changed);
      case MySubmissionsToCasesCommand():
        router.toCases(context);
    }
  }

  void _showToast(BuildContext context, Toast toast) => toast.show(
    context,
    position: ToastPosition.bottom,
    bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
  );

  @override
  Widget build(
    BuildContext context,
  ) => UiCommandsConsumer<MySubmissionsBloc, MySubmissionsCommand>(
    listener: (context, command) => unawaited(_onCommand(context, command)),
    child: BlocBuilder<MySubmissionsBloc, MySubmissionsState>(
      builder: (context, state) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) add(const MySubmissionsBackTapped());
        },
        child: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: ScreenHeader(
                  title: context.locale.submissionsTitle,
                  subtitle: _subtitle(context, state),
                  onLeadingTap: () => add(const MySubmissionsBackTapped()),
                ),
              ),
              Expanded(
                child: switch (state.phase) {
                  MySubmissionsPhase.loading => const _Loading(),
                  MySubmissionsPhase.empty => _Empty(
                    isReadOnly: state.isReadOnly,
                    onEvent: add,
                  ),
                  MySubmissionsPhase.error => _Error(
                    error: state.error ?? MySubmissionsError.server,
                    onEvent: add,
                  ),
                  MySubmissionsPhase.list => _List(state: state, onEvent: add),
                },
              ),
              // Завершённое дело — без «Отметить подачу» (Д-111).
              if (state.phase == MySubmissionsPhase.list && !state.isReadOnly)
                StickyActionBar(
                  key: _actionsKey,
                  action: AppButton(
                    label: context.locale.submissionsMark,
                    onTap: () => add(const MySubmissionsMarkTapped()),
                    variant: ButtonVariant.primaryGlow,
                    leading: AlgIcons.eventAvailable,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Подзаголовок: дело; у завершённого — «{должник} · завершено D»
/// (кадр `s7-closed`).
String _subtitle(BuildContext context, MySubmissionsState state) {
  final caseEntity = state.data?.caseEntity;
  final archivedAt = state.archivedAt;
  if (caseEntity == null || archivedAt == null) {
    return caseEntity?.displayTitle ?? state.target.caseTitle;
  }

  final locale = context.locale;
  final date = AppDateFormat.dayMonth(
    archivedAt.toLocal(),
    Localizations.localeOf(context),
  );
  final debtor = caseEntity.digest.debtorShortName;

  return debtor == null
      ? locale.casesLineArchivedNoDebtor(date)
      : locale.casesLineArchived(debtor, date);
}

/// Скелеты трёх карточек — без вкладок и липкой кнопки.
class _Loading extends StatelessWidget {
  const _Loading();

  static const int _count = 3;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: AlgLayout.scrollPadding,
    child: Column(
      children: <Widget>[
        for (var index = 0; index < _count; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: AlgLayout.screenGap),
          const SubmissionCardSkeleton(),
        ],
      ],
    ),
  );
}

/// Подач нет — без вкладок и липкой кнопки, действие в пустом состоянии.
class _Empty extends StatelessWidget {
  const _Empty({required this.isReadOnly, required this.onEvent});

  final bool isReadOnly;
  final ValueChanged<MySubmissionsEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            title: locale.submissionsEmptyTitle,
            text: locale.submissionsEmptyText,
            actionLabel: isReadOnly ? null : locale.submissionsMark,
            onAction: isReadOnly
                ? null
                : () => onEvent(const MySubmissionsMarkTapped()),
          ),
        ),
      ),
    );
  }
}

/// Нет сети и `5xx` — «Повторить»; `404` — «К списку дел».
class _Error extends StatelessWidget {
  const _Error({required this.error, required this.onEvent});

  final MySubmissionsError error;
  final ValueChanged<MySubmissionsEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          child: switch (error) {
            MySubmissionsError.offline => EmptyState(
              illustration: EmptyKind.offline,
              title: locale.submissionsOfflineTitle,
              text: locale.submissionsOfflineText,
              actionLabel: locale.commonRetry,
              onAction: () => onEvent(const MySubmissionsRequested()),
            ),
            MySubmissionsError.server => EmptyState(
              illustration: EmptyKind.offline,
              title: locale.submissionsServerTitle,
              text: locale.submissionsServerText,
              actionLabel: locale.commonRetry,
              onAction: () => onEvent(const MySubmissionsRequested()),
            ),
            MySubmissionsError.notFound => EmptyState(
              title: locale.submissionsNotFoundTitle,
              text: locale.submissionsNotFoundText,
              actionLabel: locale.submissionsNotFoundAction,
              onAction: () => onEvent(const MySubmissionsToCasesTapped()),
            ),
          },
        ),
      ),
    );
  }
}

/// Вкладки и карточки выбранной; пустая вкладка — подпись по центру.
class _List extends StatelessWidget {
  const _List({required this.state, required this.onEvent});

  /// Вкладки по порядку экрана.
  static const List<SubmissionTab> _tabs = <SubmissionTab>[
    SubmissionTab.active,
    SubmissionTab.answered,
    SubmissionTab.all,
  ];

  final MySubmissionsState state;
  final ValueChanged<MySubmissionsEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final summary = state.data?.summary;
    final items = state.items;

    String label(SubmissionTab tab) {
      final count = summary?.countIn(tab) ?? 0;

      return switch (tab) {
        SubmissionTab.active =>
          count > 0
              ? locale.submissionsTabActiveCount(count)
              : locale.submissionsTabActive,
        SubmissionTab.answered =>
          count > 0
              ? locale.submissionsTabAnsweredCount(count)
              : locale.submissionsTabAnswered,
        SubmissionTab.all => locale.submissionsTabAll,
      };
    }

    final archivedAt = state.archivedAt;
    final topPadding = AlgLayout.scrollPadding.copyWith(bottom: 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (archivedAt != null)
          Padding(
            padding: topPadding,
            child: InfoBanner(
              icon: AlgIcons.taskAlt,
              tone: BannerTone.surface,
              text: locale.casesArchivedBanner(
                AppDateFormat.dayMonth(
                  archivedAt.toLocal(),
                  Localizations.localeOf(context),
                ),
              ),
            ),
          ),
        Padding(
          padding: topPadding,
          child: SegmentedTabs(
            items: <String>[for (final tab in _tabs) label(tab)],
            selectedIndex: _tabs.indexOf(state.tab),
            onChanged: (index) =>
                onEvent(MySubmissionsTabSelected(_tabs[index])),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? _EmptyTab(tab: state.tab)
              : _Cards(
                  items: items,
                  isReadOnly: state.isReadOnly,
                  onEvent: onEvent,
                ),
        ),
      ],
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({
    required this.items,
    required this.isReadOnly,
    required this.onEvent,
  });

  final List<SubmissionItem> items;
  final bool isReadOnly;
  final ValueChanged<MySubmissionsEvent> onEvent;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: AlgLayout.screenGap),
    itemBuilder: (context, index) => SubmissionTile(
      item: items[index],
      isReadOnly: isReadOnly,
      onEvent: onEvent,
    ),
  );
}

/// Пустая вкладка — текст `caption` по центру, без иллюстрации.
class _EmptyTab extends StatelessWidget {
  const _EmptyTab({required this.tab});

  final SubmissionTab tab;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Center(
      child: Padding(
        padding: AlgLayout.scrollPadding,
        child: Text(
          switch (tab) {
            SubmissionTab.active => locale.submissionsEmptyActive,
            SubmissionTab.answered ||
            SubmissionTab.all => locale.submissionsEmptyAnswered,
          },
          textAlign: TextAlign.center,
          style: AlgTypography.caption.copyWith(
            color: context.alg.onSurfaceMuted,
          ),
        ),
      ),
    );
  }
}
