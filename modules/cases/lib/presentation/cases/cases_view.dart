import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/presentation/actions/case_actions_sheet.dart';
import 'package:cases/presentation/actions/case_dialogs.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:cases/presentation/actions/rename/rename_case_sheet.dart';
import 'package:cases/presentation/cases/bloc/cases_bloc.dart';
import 'package:cases/presentation/cases/case_card_mapper.dart';
import 'package:cases/presentation/cases/cases_sheet.dart';
import 'package:cases/presentation/cases/cases_sheet_choice.dart';
import 'package:cases/presentation/cases/now_texts.dart';
import 'package:cases/presentation/widgets/case_state_pill.dart';
import 'package:cases/router/cases_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/widgets.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Список дел S2 (D68, D69, «02 Дела», `start-2a…2d`, AG-0030 `s2-sorted`):
/// корень приложения при любом числе дел. Шапка «Мои дела», над списком —
/// «Сейчас» с самым срочным действием, «ДЕЛА · N» в порядке `CaseOrder`:
/// одно дело — полная карточка, 2+ — компактные; «Новое дело» в нижней
/// панели — `secondary md50`, когда есть «Сейчас». Баннера «План устарел»
/// нет (SPEC §4). Состояния: загрузка, пусто, «Нет связи», гость.
///
/// Возврат на экран и pull-to-refresh — тихий перезапрос.
class CasesView extends StatefulWidget {
  const CasesView({required this.router, required this.renameBloc, super.key});

  final CasesRouter router;

  /// Блок шита переименования — фабрика из `_screen.dart` (AG-0031).
  final RenameCaseBloc Function(CaseSummary summary) renameBloc;

  @override
  State<CasesView> createState() => _CasesViewState();
}

class _CasesViewState extends State<CasesView>
    with AddEventStateful<CasesView, CasesBloc, CasesEvent> {
  /// Липкая панель: тосты встают над ней.
  final GlobalKey _actionsKey = GlobalKey();

  /// Висит тост удаления: уходя с S2, его снимаем — «Отменить» только здесь.
  bool _isRemovalToastShown = false;

  @override
  void dispose() {
    _dismissRemovalToast();
    super.dispose();
  }

  void _dismissRemovalToast() {
    if (_isRemovalToastShown) Toast.dismissCurrent();
  }

  void _showToast(
    BuildContext context,
    Toast toast, {
    VoidCallback? onDismissed,
    Duration duration = Toast.displayDuration,
  }) => toast.show(
    context,
    position: ToastPosition.bottom,
    bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
    duration: duration,
    onDismissed: onDismissed,
  );

  Future<void> _onCommand(BuildContext context, CasesCommand command) async {
    final router = widget.router;

    switch (command) {
      case CasesOpenCaseCommand(:final caseId):
        router.openCase(context, caseId: caseId);
      case CasesOpenTurnCommand(:final caseId, :final turnId):
        router.openTurn(context, caseId: caseId, turnId: turnId);
      case CasesOpenPlanCommand(:final caseId, :final turnId):
        router.openPlan(context, caseId: caseId, turnId: turnId);
      case CasesOpenComplaintCommand(:final target):
        router.openComplaint(context, target);
      case CasesOpenSituationCommand(:final caseId, :final caseTitle):
        router.openSituation(context, caseId: caseId, caseTitle: caseTitle);
      case CasesOpenIntakeCommand():
        router.openIntake(context);
      case CasesOpenLoginCommand():
        router.openLogin(context);
      case CasesOpenProfileCommand():
        router.openProfile(context);
      case CasesShowSheetCommand(:final items):
        final choice = await CasesSheet.show(context, items);
        if (!mounted) return;
        switch (choice) {
          case CasesSheetAction(:final item):
            add(CasesNowActionTapped(item));
          case CasesSheetCase(:final item):
            add(CasesNowCaseTapped(item));
          case null:
            break;
        }
      case CasesToastCommand(:final toast):
        Toast(
          icon: AlgIcons.cloudOff,
          text: switch (toast) {
            CasesToast.noConnection => context.locale.commonNoConnection,
            CasesToast.startFailed => context.locale.casesStartFailedToast,
          },
        ).show(
          context,
          position: ToastPosition.bottom,
          bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
        );
      case CasesStaleToastCommand(:final reason):
        // Команда приходит вместе со сменой фазы на список: липкой панели
        // ещё нет, и тост встал бы поверх «Новое дело».
        await WidgetsBinding.instance.endOfFrame;
        if (!context.mounted) return;
        final locale = context.locale;
        Toast(
          icon: switch (reason) {
            CasesStaleReason.offline => AlgIcons.emptyOffline,
            CasesStaleReason.serverError => AlgIcons.error,
          },
          tone: switch (reason) {
            CasesStaleReason.offline => ToastTone.neutral,
            CasesStaleReason.serverError => ToastTone.error,
          },
          text: switch (reason) {
            CasesStaleReason.offline => locale.casesStaleOfflineToast,
            CasesStaleReason.serverError => locale.casesStaleServerToast,
          },
          actionLabel: locale.commonRetry,
          onAction: () => add(const CasesRefreshed()),
        ).show(
          context,
          position: ToastPosition.bottom,
          bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
        );
      case CasesShowActionsCommand(
        :final menu,
        :final summary,
        :final draftStep,
      ):
        final action = await CaseActionsSheet.show(context, menu);
        if (action == null || !mounted) return;
        add(CasesActionChosen(action, summary: summary, draftStep: draftStep));
      case CasesConfirmDeleteCommand(
        :final removal,
        :final details,
        :final summary,
      ):
        final isConfirmed = summary == null
            ? await CaseDialogs.confirmDeleteDraft(context, details: details)
            : await CaseDialogs.confirmDelete(
                context,
                title: summary.displayTitle,
                details: details,
              );
        if (isConfirmed && mounted) add(CasesDeleteConfirmed(removal));
      case CasesConfirmArchiveCommand(:final caseId):
        final isConfirmed = await CaseDialogs.confirmArchive(context);
        if (isConfirmed && mounted) add(CasesArchiveConfirmed(caseId));
      case CasesOpenRenameCommand(:final summary):
        final outcome = await RenameCaseSheet.show(
          context,
          createBloc: () => widget.renameBloc(summary),
        );
        // Название из ответа видно после перезапроса; завершили на другом
        // устройстве — дело переедет в «Завершённые» им же.
        if (outcome != null && mounted) {
          add(const CasesRefreshed(isUserInitiated: false));
        }
      case CasesRemovalToastCommand(:final removal):
        _showRemovalToast(context, removal);
      case CasesActionToastCommand(:final toast, :final retry):
        _showToast(context, _actionToast(context, toast, retry));
    }
  }

  /// «Дело удалено · Отменить», 5 с (SPEC §3). Закрылся без «Отменить» —
  /// удаление уходит; блок к этому моменту может быть закрыт (ушли с S2),
  /// тогда очередь уже отправила его сама.
  void _showRemovalToast(BuildContext context, CaseRemoval removal) {
    final bloc = context.read<CasesBloc>();
    final locale = context.locale;
    _isRemovalToastShown = true;

    _showToast(
      context,
      Toast(
        icon: AlgIcons.delete,
        text: removal is DraftDeletion
            ? locale.caseDraftDeletedToast
            : locale.caseDeletedToast,
        actionLabel: locale.caseUndo,
        onAction: () {
          _isRemovalToastShown = false;
          if (!bloc.isClosed) bloc.add(CasesRemovalUndone(removal));
        },
      ),
      duration: _removalToastDuration,
      onDismissed: () {
        _isRemovalToastShown = false;
        if (!bloc.isClosed) bloc.add(CasesRemovalToastClosed(removal));
      },
    );
  }

  static const Duration _removalToastDuration = Duration(seconds: 5);

  Toast _actionToast(
    BuildContext context,
    CasesActionToast toast,
    CasesEvent? retry,
  ) {
    final locale = context.locale;
    final isSuccess =
        toast == CasesActionToast.archived ||
        toast == CasesActionToast.restored;

    return Toast(
      icon: isSuccess ? AlgIcons.checkCircle : AlgIcons.error,
      tone: isSuccess ? ToastTone.success : ToastTone.error,
      text: switch (toast) {
        CasesActionToast.archived => locale.caseArchivedToast,
        CasesActionToast.restored => locale.caseRestoredToast,
        CasesActionToast.archiveFailed => locale.caseArchiveFailed,
        CasesActionToast.restoreFailed => locale.caseRestoreFailed,
        CasesActionToast.deleteFailed => locale.caseDeleteFailed,
      },
      actionLabel: retry == null ? null : locale.commonRetry,
      onAction: retry == null ? null : () => add(retry),
    );
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<CasesBloc, CasesCommand>(
        listener: (context, command) => unawaited(_onCommand(context, command)),
        child: OnReturn(
          onReturn: () => add(const CasesRefreshed(isUserInitiated: false)),
          // Ушли с S2 — «Отменить» больше не работает (SPEC §3): тост
          // снимается, его удаление уходит.
          onLeave: _dismissRemovalToast,
          child: BlocBuilder<CasesBloc, CasesState>(
            builder: (context, state) {
              // Видимое — без дел, которые ждут удаления (AG-0031).
              final overview = state.visible;
              final phase = state.shownPhase;
              final hasNow = overview?.now.top != null;

              return Scaffold(
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SafeArea(
                      bottom: false,
                      child: RootHeader(
                        title: context.locale.casesTitle,
                        // Профиль — и гостю, и вошедшему (D71).
                        trailing: IconCircleButton(
                          icon: AlgIcons.person,
                          onTap: () => add(const CasesProfileTapped()),
                          semanticLabel: context.locale.profileTitle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: switch (phase) {
                        CasesPhase.loading => const _Loading(),
                        CasesPhase.empty => _Empty(
                          isGuest: state.isGuest,
                          onEvent: add,
                        ),
                        CasesPhase.offline => _Unavailable(
                          title: context.locale.casesOfflineTitle,
                          text: context.locale.casesOfflineText,
                          onEvent: add,
                        ),
                        CasesPhase.serverError => _Unavailable(
                          title: context.locale.casesServerTitle,
                          text: context.locale.casesServerText,
                          onEvent: add,
                        ),
                        CasesPhase.list when overview != null => _List(
                          overview: overview,
                          openingCaseId: state.openingCaseId,
                          isArchivedExpanded: state.isArchivedExpanded,
                          onEvent: add,
                        ),
                        CasesPhase.list => const _Loading(),
                      },
                    ),
                    if (phase == CasesPhase.list)
                      StickyActionBar(
                        key: _actionsKey,
                        // При «Сейчас» — `secondary md50`: главное действие
                        // в карточке (`start-2a`); без неё — главная кнопка.
                        action: AppButton(
                          label: context.locale.casesNewCase,
                          onTap: () => add(const CasesNewCaseTapped()),
                          leading: AlgIcons.add,
                          variant: hasNow
                              ? ButtonVariant.secondary
                              : ButtonVariant.primaryGlow,
                          size: hasNow ? ButtonSize.md50 : ButtonSize.lg54,
                          isLoading: state.isStarting,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      );
}

/// Скелеты трёх карточек без скелета «Сейчас» (Д-83): полная и две
/// компактные, как в «S2 · загрузка».
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: AlgLayout.scrollPadding,
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CaseCardSkeleton(),
        SizedBox(height: AlgLayout.screenGap),
        CaseCardSkeleton(isCompact: true),
        SizedBox(height: AlgLayout.screenGap),
        CaseCardSkeleton(isCompact: true),
      ],
    ),
  );
}

/// Дел нет: «Пока нет ни одного дела», «Что понадобится»; гостю —
/// «У меня уже есть аккаунт» (D51).
class _Empty extends StatelessWidget {
  const _Empty({required this.isGuest, required this.onEvent});

  final bool isGuest;
  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: AlgLayout.scrollPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              EmptyState(
                title: locale.casesEmptyTitle,
                text: locale.casesEmptyText,
                actionLabel: locale.casesEmptyAction,
                onAction: () => onEvent(const CasesNewCaseTapped()),
              ),
              const SizedBox(height: AlgLayout.screenGap),
              RequirementsCard(
                title: locale.casesRequirementsTitle,
                items: <RequirementItem>[
                  RequirementItem(
                    icon: AlgIcons.gavel,
                    title: locale.casesRequirementWrit,
                  ),
                  RequirementItem(
                    icon: AlgIcons.person,
                    title: locale.casesRequirementDebtor,
                  ),
                  RequirementItem(
                    icon: AlgIcons.receipt,
                    title: locale.casesRequirementCase,
                  ),
                ],
              ),
              if (isGuest) _LoginLink(onEvent: onEvent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Нет сети или `5xx`, кэша нет — только «Повторить», без липкой кнопки
/// (SPEC AG-0031 §5). Иллюстрация у обоих — `offline`.
class _Unavailable extends StatelessWidget {
  const _Unavailable({
    required this.title,
    required this.text,
    required this.onEvent,
  });

  final String title;
  final String text;
  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            illustration: EmptyKind.offline,
            title: title,
            text: text,
            actionLabel: locale.commonRetry,
            onAction: () => onEvent(const CasesRequested()),
          ),
        ),
      ),
    );
  }
}

class _LoginLink extends StatelessWidget {
  const _LoginLink({required this.onEvent});

  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) => AppButton(
    label: context.locale.commonHaveAccount,
    onTap: () => onEvent(const CasesLoginTapped()),
    variant: ButtonVariant.text,
  );
}

class _List extends StatelessWidget {
  const _List({
    required this.overview,
    required this.openingCaseId,
    required this.isArchivedExpanded,
    required this.onEvent,
  });

  final CasesOverview overview;

  /// Дело, чья жалоба открывается, — кнопка «Сейчас» в загрузке.
  final String? openingCaseId;
  final bool isArchivedExpanded;
  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final now = overview.now.top;
    final cases = overview.cases;
    final isCompact = cases.length > 1;

    return RefreshIndicator(
      onRefresh: () {
        final done = Completer<void>();
        onEvent(CasesRefreshed(done: done));

        return done.future;
      },
      child: ListView(
        padding: AlgLayout.scrollPadding,
        // Прокрутка и при коротком списке — иначе pull-to-refresh не тянется.
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          if (now != null) ...<Widget>[
            SectionCaps(title: locale.casesNowCaps),
            const SizedBox(height: AlgLayout.titleGapTop),
            _Now(
              item: now,
              moreCount: overview.now.moreCount,
              isOpening: now.caseId == openingCaseId,
              onEvent: onEvent,
            ),
            const SizedBox(height: AlgLayout.screenGap),
          ],
          if (overview.isOnlyArchived)
            // Д-105: дел в работе нет, завершённые есть.
            EmptyState(
              title: locale.casesNoActiveTitle,
              text: locale.casesNoActiveText,
            )
          else ...<Widget>[
            SectionCaps(title: locale.casesListCaps, count: cases.length),
            const SizedBox(height: AlgLayout.titleGapTop),
            for (final (index, item) in cases.indexed) ...<Widget>[
              if (index > 0) const SizedBox(height: AlgLayout.screenGap),
              _Case(item: item, isCompact: isCompact, onEvent: onEvent),
            ],
          ],
          if (overview.archived.isNotEmpty)
            _Archived(
              cases: overview.archived,
              // При одних завершённых — раскрыты всегда (Д-105).
              isExpanded: overview.isOnlyArchived || isArchivedExpanded,
              isCollapsible: !overview.isOnlyArchived,
              onEvent: onEvent,
            ),
          if (overview.isGuest) _LoginLink(onEvent: onEvent),
        ],
      ),
    );
  }
}

class _Now extends StatelessWidget {
  const _Now({
    required this.item,
    required this.moreCount,
    required this.isOpening,
    required this.onEvent,
  });

  final NowItem item;
  final int moreCount;
  final bool isOpening;
  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final texts = NowTexts.of(context, item);

    return NowCard(
      tone: texts.tone,
      icon: texts.icon,
      caseLabel: texts.caseLabel,
      title: texts.title,
      text: texts.text,
      action: AppButton(
        label: texts.action,
        onTap: () => onEvent(CasesNowActionTapped(item)),
        size: ButtonSize.md50,
        isLoading: isOpening,
      ),
      moreLabel: moreCount > 0 ? context.locale.casesNowMore(moreCount) : null,
      onMore: moreCount > 0 ? () => onEvent(const CasesMoreTapped()) : null,
    );
  }
}

/// Карточка дела во всех состояниях (AG-0030 SPEC §2): пилюля, подпись,
/// счётчики; у полной — прогресс срока; у гостевого — пометка.
class _Case extends StatelessWidget {
  const _Case({
    required this.item,
    required this.isCompact,
    required this.onEvent,
  });

  final CaseListItem item;
  final bool isCompact;
  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final view = CaseCardMapper(
      context.locale,
      Localizations.localeOf(context),
    ).map(item, isFull: !isCompact);

    return CaseCard(
      eyebrow: view.eyebrow,
      title: view.title,
      subtitle: view.subtitle,
      status: CaseStatePill.of(context, item.state),
      counters: view.counters,
      progress: view.progress,
      metaStart: view.metaStart,
      metaEnd: view.metaEnd,
      isCompact: isCompact,
      isSubtitleError: view.hasError,
      hasErrorBorder: view.hasError,
      onTap: () => onEvent(CasesCaseTapped(item)),
      // Шит «Действия с делом» — у любой карточки списка (Д-106).
      onLongPress: () => onEvent(
        CasesActionsRequested(
          summary: item.summary,
          draftStep: item.state.draftStep,
        ),
      ),
    );
  }
}

/// «Завершённые · N» (SPEC AG-0031 §4): по дате завершения, приглушённые
/// компактные карточки с пилюлей «Завершено».
class _Archived extends StatelessWidget {
  const _Archived({
    required this.cases,
    required this.isExpanded,
    required this.isCollapsible,
    required this.onEvent,
  });

  final List<CaseSummary> cases;
  final bool isExpanded;
  final bool isCollapsible;
  final ValueChanged<CasesEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final appLocale = Localizations.localeOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AlgLayout.titleGapTop),
        CollapsibleSectionHeader(
          title: locale.casesArchivedSection,
          count: cases.length,
          isExpanded: isExpanded,
          onTap: isCollapsible
              ? () => onEvent(const CasesArchivedToggled())
              : null,
        ),
        if (isExpanded)
          for (final (index, summary) in cases.indexed) ...<Widget>[
            if (index > 0) const SizedBox(height: AlgLayout.screenGap),
            CaseCard(
              title: summary.displayTitle,
              subtitle: _subtitle(locale, appLocale, summary),
              status: StatusPill(
                label: locale.casesPillArchived,
                tone: AlgStatusTone.inProgress,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              isMuted: true,
              onTap: () => onEvent(CasesArchivedTapped(summary.id)),
              onLongPress: () =>
                  onEvent(CasesActionsRequested(summary: summary)),
            ),
          ],
      ],
    );
  }

  static String? _subtitle(
    AppLocalizations locale,
    Locale appLocale,
    CaseSummary summary,
  ) {
    final archivedAt = summary.archivedAt;
    final debtor = summary.digest.debtorShortName;
    if (archivedAt == null) return debtor;

    final date = AppDateFormat.dayMonth(archivedAt.toLocal(), appLocale);

    return debtor == null
        ? locale.casesLineArchivedNoDebtor(date)
        : locale.casesLineArchived(debtor, date);
  }
}
