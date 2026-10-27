import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/fact_sections.dart';
import 'package:cases/presentation/hub/bloc/case_hub_bloc.dart';
import 'package:cases/presentation/hub/hub_texts.dart';
import 'package:cases/presentation/widgets/case_state_pill.dart';
import 'package:cases/presentation/widgets/on_return.dart';
import 'package:cases/router/case_hub_router.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Хаб дела S3 (D68, «02 Дела»): сводка, текущий план, документы, факты
/// только для чтения; главное действие — в нижней панели. Состояния: план
/// есть, черновик, план устарел, `stop`; загрузка, «Дело не найдено»,
/// ошибка с «Повторить». История, «Что изменилось» и правка фактов —
/// отдельные задачи.
class CaseHubView extends StatelessWidget {
  const CaseHubView({required this.router, super.key});

  final CaseHubRouter router;

  void _onCommand(BuildContext context, CaseHubCommand command) {
    final caseId = context.read<CaseHubBloc>().state.caseId;

    switch (command) {
      case CaseHubOpenPlanCommand(:final turnId):
        router.openPlan(context, caseId: caseId, turnId: turnId);
      case CaseHubOpenSituationCommand(:final caseTitle, :final previousText):
        router.openSituation(
          context,
          caseId: caseId,
          caseTitle: caseTitle,
          previousText: previousText,
        );
      case CaseHubOpenTurnCommand(:final turnId):
        router.openTurn(context, caseId: caseId, turnId: turnId);
      case CaseHubOpenIntakeCommand():
        router.openIntake(context);
      case CaseHubBackCommand():
        router.back(context);
      case CaseHubToCasesCommand():
        router.toCases(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CaseHubBloc>();

    return UiCommandsConsumer<CaseHubBloc, CaseHubCommand>(
      listener: _onCommand,
      child: OnReturn(
        onReturn: () => bloc.add(const CaseHubRefreshed()),
        child: BlocBuilder<CaseHubBloc, CaseHubState>(
          builder: (context, state) {
            final data = state.data;
            final cached = state.cachedHeader;
            final locale = context.locale;

            return Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SafeArea(
                    bottom: false,
                    child: ScreenHeader(
                      title:
                          data?.title ??
                          cached?.displayTitle ??
                          locale.casesHubFallbackTitle,
                      subtitle: switch ((data, cached)) {
                        (final data?, _) => _subtitle(context, data),
                        // Без сети — должник из кэша списка (Д-104).
                        (null, final cached?) =>
                          cached.digest.debtorShortName ?? locale.casesTitle,
                        (null, null) => locale.casesTitle,
                      },
                      onLeadingTap: () => bloc.add(const CaseHubBackTapped()),
                    ),
                  ),
                  Expanded(
                    child: switch (state.phase) {
                      CaseHubPhase.loading => const _Loading(),
                      CaseHubPhase.error => _Error(
                        error: state.error ?? CaseHubError.server,
                        onEvent: bloc.add,
                      ),
                      CaseHubPhase.ready when data != null => _Hub(
                        data: data,
                        expanded: state.expanded,
                        onEvent: bloc.add,
                      ),
                      CaseHubPhase.ready => const _Loading(),
                    },
                  ),
                  if (state.phase == CaseHubPhase.ready && data != null)
                    _MainAction(data: data, onEvent: bloc.add),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static String _subtitle(BuildContext context, CaseHubData data) {
    final locale = context.locale;
    final plan = data.plan;

    return switch (data.kind) {
      CaseHubKind.stop => locale.casesHubSubtitleStop,
      CaseHubKind.draft => locale.casesHubSubtitleDraft,
      CaseHubKind.plan || CaseHubKind.stale =>
        plan == null
            ? locale.casesHubSubtitleDraft
            : locale.casesHubSubtitlePlan(
                HubTexts.dayMonth(context, plan.createdAt),
              ),
    };
  }
}

class _MainAction extends StatelessWidget {
  const _MainAction({required this.data, required this.onEvent});

  final CaseHubData data;
  final ValueChanged<CaseHubEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final (label, icon) = switch (data.kind) {
      _ when data.isProcessing => (locale.casesHubOpenTurn, AlgIcons.schedule),
      CaseHubKind.plan => (locale.casesHubSituationChanged, AlgIcons.edit),
      CaseHubKind.draft => (locale.casesHubDescribe, AlgIcons.chatBubble),
      CaseHubKind.stale => (locale.casesHubUpdatePlan, AlgIcons.refresh),
      CaseHubKind.stop => (locale.casesHubWhatNext, AlgIcons.arrowForward),
    };

    return StickyActionBar(
      action: AppButton(
        label: label,
        onTap: () => onEvent(const CaseHubMainActionTapped()),
        variant: ButtonVariant.primaryGlow,
        leading: icon,
      ),
      caption: data.kind == CaseHubKind.plan && !data.isProcessing
          ? locale.casesHubSituationCaption
          : null,
    );
  }
}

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
      ],
    ),
  );
}

class _Error extends StatelessWidget {
  const _Error({required this.error, required this.onEvent});

  final CaseHubError error;
  final ValueChanged<CaseHubEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          child: switch (error) {
            CaseHubError.offline => EmptyState(
              illustration: EmptyKind.offline,
              title: locale.casesHubOfflineTitle,
              text: locale.casesHubOfflineText,
              actionLabel: locale.commonRetry,
              onAction: () => onEvent(const CaseHubRequested()),
            ),
            CaseHubError.server => EmptyState(
              illustration: EmptyKind.offline,
              title: locale.casesHubServerTitle,
              text: locale.casesHubServerText,
              actionLabel: locale.commonRetry,
              onAction: () => onEvent(const CaseHubRequested()),
            ),
            CaseHubError.notFound => EmptyState(
              title: locale.casesHubNotFoundTitle,
              text: locale.casesHubNotFoundText,
              actionLabel: locale.casesHubNotFoundAction,
              onAction: () => onEvent(const CaseHubToCasesTapped()),
            ),
          },
        ),
      ),
    );
  }
}

class _Hub extends StatelessWidget {
  const _Hub({
    required this.data,
    required this.expanded,
    required this.onEvent,
  });

  final CaseHubData data;
  final Set<FactSectionKind> expanded;
  final ValueChanged<CaseHubEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final facts = data.facts;
    final plan = data.plan;
    final documents = data.documents;
    final isStale = data.kind == CaseHubKind.stale;

    return ListView(
      padding: AlgLayout.scrollPadding,
      children: <Widget>[
        if (isStale) ...<Widget>[
          InfoBanner(
            icon: AlgIcons.info,
            text: locale.casesHubStaleBanner(
              HubTexts.dayMonth(context, data.updatedAt),
            ),
            actionLabel: locale.casesHubStaleBannerAction,
            onAction: () => onEvent(const CaseHubMainActionTapped()),
          ),
          const SizedBox(height: AlgLayout.screenGap),
        ],
        CaseSummaryCard(
          title: facts.debtor?.fullName ?? locale.casesHubDebtorUnknown,
          subtitle: HubTexts.debtorSubtitle(context, facts),
          status: CaseStatePill.of(context, data.state),
          metric: HubTexts.debtValue(context, facts),
          detail: HubTexts.enforcementValue(context, facts),
        ),
        const SizedBox(height: AlgLayout.screenGap),
        if (data.isProcessing) ...<Widget>[
          CallToPlan(
            title: locale.casesHubProcessingTitle,
            text: locale.casesHubProcessingText,
            icon: AlgIcons.schedule,
          ),
          const SizedBox(height: AlgLayout.screenGap),
        ] else if (data.kind == CaseHubKind.draft) ...<Widget>[
          CallToPlan(
            title: locale.casesHubNoPlanTitle,
            text: locale.casesHubNoPlanText,
          ),
          const SizedBox(height: AlgLayout.screenGap),
        ],
        if (data.kind == CaseHubKind.stop) ...<Widget>[
          CallToPlan(
            title: locale.casesHubStopTitle,
            text: locale.casesHubStopText,
            icon: AlgIcons.info,
          ),
          const SizedBox(height: AlgLayout.screenGap),
        ],
        if (plan != null) ...<Widget>[
          SectionCaps(title: locale.casesHubPlanCaps),
          const SizedBox(height: AlgLayout.titleGapTop),
          _PlanCard(plan: plan, isStale: isStale, onEvent: onEvent),
          const SizedBox(height: AlgLayout.screenGap),
        ],
        if (documents != null && documents.total > 0) ...<Widget>[
          SectionCaps(
            title: locale.casesHubDocumentsCaps,
            count: documents.total,
          ),
          const SizedBox(height: AlgLayout.titleGapTop),
          SummaryCard(
            metrics: <MetricItem>[
              MetricItem(
                value: '${documents.ready}',
                label: locale.casesHubReady,
              ),
              MetricItem(
                value: '${documents.missing}',
                label: locale.casesHubMissing,
                isAccent: documents.missing > 0,
              ),
            ],
            link: LinkRow(
              title: locale.casesHubAllDocuments,
              onTap: () => onEvent(const CaseHubPlanTapped()),
            ),
          ),
          const SizedBox(height: AlgLayout.screenGap),
        ],
        SectionCaps(title: locale.casesHubFactsCaps),
        const SizedBox(height: AlgLayout.titleGapTop),
        FactList(
          children: <Widget>[
            for (final kind in FactSectionKind.values)
              _Fact(
                texts: FactSectionTexts.of(context, kind, facts, data.catalog),
                isExpanded: expanded.contains(kind),
                canFill: data.canFillIntake,
                onEvent: onEvent,
              ),
          ],
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.isStale,
    required this.onEvent,
  });

  final PlanDigest plan;
  final bool isStale;
  final ValueChanged<CaseHubEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final nearest = plan.nearestDeadline;
    void open() => onEvent(const CaseHubPlanTapped());

    if (isStale) {
      return SummaryCard(
        text: plan.summary,
        isTextMuted: true,
        link: LinkRow(
          title: locale.casesHubOpenOldPlan,
          meta: locale.casesHubPlanVersion(plan.version),
          muted: true,
          onTap: open,
        ),
      );
    }

    return SummaryCard(
      text: plan.summary,
      metrics: <MetricItem>[
        MetricItem(
          value: '${plan.stepCount}',
          label: locale.casesHubSteps(plan.stepCount),
        ),
        MetricItem(
          value: '${plan.documentCount}',
          label: locale.casesHubDocuments(plan.documentCount),
        ),
        if (nearest == null)
          MetricItem(value: '—', label: locale.casesHubNearest, isMuted: true)
        else
          MetricItem(
            value: AppDateFormat.dayMonthShort(
              nearest,
              Localizations.localeOf(context),
            ),
            label: locale.casesHubNearest,
            isAccent: true,
          ),
      ],
      link: LinkRow(
        title: locale.casesHubOpenPlan,
        meta: locale.casesHubPlanMeta(
          plan.version,
          HubTexts.dayMonth(context, plan.createdAt),
        ),
        onTap: open,
      ),
    );
  }
}

/// Секция фактов: заполненная раскрывается; пустая у дела из анкеты на
/// устройстве — «Заполнить», иначе — «Не заполнено» без нажатия.
class _Fact extends StatelessWidget {
  const _Fact({
    required this.texts,
    required this.isExpanded,
    required this.canFill,
    required this.onEvent,
  });

  final FactSectionTexts texts;
  final bool isExpanded;
  final bool canFill;
  final ValueChanged<CaseHubEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    void toggle() => onEvent(CaseHubFactToggled(texts.kind));

    if (!texts.isFilled) {
      return canFill
          ? FactRow.unfilled(
              title: texts.title,
              summary: locale.casesFactEmpty,
              fillLabel: locale.casesFactFill,
              onTap: () => onEvent(const CaseHubFillTapped()),
            )
          : FactRow(
              title: texts.title,
              summary: locale.casesFactEmpty,
              onTap: null,
            );
    }

    if (isExpanded && texts.entries.isNotEmpty) {
      return FactExpanded(
        title: texts.title,
        entries: texts.entries,
        onCollapse: toggle,
      );
    }

    return FactRow(
      title: texts.title,
      summary: texts.summary,
      onTap: texts.entries.isEmpty ? null : toggle,
    );
  }
}
