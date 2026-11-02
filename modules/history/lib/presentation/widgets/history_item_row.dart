import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:history/domain/clarification_resolver.dart';
import 'package:history/domain/entities/clarification_line.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:ui_kit/ui_kit.dart';

/// Строка события S10 по виду (SPEC AG-0033 §2):
///
/// | Событие | Слева | Заголовок | Подпись | Нажатие |
/// |---|---|---|---|---|
/// | создание | точка | Дело создано | дата и время | — |
/// | ход | `chat_bubble` | Ситуация описана / изменилась | суть · исход · N уточнений | раскрыть |
/// | версия плана | точка `primary` | План · версия N | шагов · документов | S8 / S8 в архиве |
/// | подача | `event_available` | Подано N документов | канал | «Мои подачи» |
/// | ответ | `mark_email_unread` | Ответ пристава: {вид} | документ · срок жалобы | «Мои подачи» |
///
/// Суть хода `gist` — без кавычек: её формулирует модель, а не человек
/// (⏳ Д-126).
class HistoryItemRow extends StatelessWidget {
  const HistoryItemRow({
    required this.item,
    required this.state,
    required this.onEvent,
    super.key,
  });

  final CaseHistoryItem item;
  final CaseHistoryState state;
  final ValueChanged<CaseHistoryEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final systemLocale = Localizations.localeOf(context);

    return switch (item) {
      HistoryCaseCreated(:final at) => HistoryEventRow.dot(
        title: locale.historyCaseCreated,
        subtitle: _dateTime(locale, systemLocale, at),
      ),
      final HistoryTurn turn => _TurnRow(
        turn: turn,
        state: state,
        onEvent: onEvent,
      ),
      final HistoryPlanVersion plan => HistoryEventRow.dot(
        title: locale.historyPlanTitle(plan.version),
        subtitle: locale.historyPlanMetrics(
          locale.historyPlanSteps(plan.stepsCount),
          locale.historyPlanDocuments(plan.documentsCount),
        ),
        isPrimary: true,
        trailing: plan.isCurrent
            ? HistoryEventStatus(
                StatusPill(
                  label: locale.historyPlanCurrent,
                  tone: AlgStatusTone.needsUser,
                ),
              )
            : const HistoryEventChevron(),
        onTap: () => onEvent(CaseHistoryPlanTapped(plan.id)),
      ),
      HistorySubmission(:final count, :final channel) => HistoryEventRow.icon(
        icon: AlgIcons.eventAvailable,
        tone: HistoryEventTone.success,
        title: locale.historySubmissionTitle(count),
        subtitle: switch (channel) {
          SubmissionChannel.inPerson => locale.historySubmissionInPerson,
          SubmissionChannel.post => locale.historySubmissionPost,
          SubmissionChannel.unknown => null,
        },
        trailing: const HistoryEventChevron(),
        onTap: () => onEvent(const CaseHistorySubmissionsTapped()),
      ),
      final HistoryResponse response => HistoryEventRow.icon(
        icon: AlgIcons.markEmailUnread,
        tone: switch (response.response) {
          SubmissionResponse.refusal ||
          SubmissionResponse.formalReply => HistoryEventTone.error,
          _ => HistoryEventTone.muted,
        },
        title: _responseTitle(locale, response.response),
        subtitle: _responseSubtitle(locale, systemLocale, response),
        trailing: const HistoryEventChevron(),
        onTap: () => onEvent(const CaseHistorySubmissionsTapped()),
      ),
    };
  }

  static String _responseTitle(
    AppLocalizations locale,
    SubmissionResponse response,
  ) => switch (response) {
    SubmissionResponse.refusal => locale.historyResponseTitle('refusal'),
    SubmissionResponse.formalReply => locale.historyResponseTitle(
      'formal_reply',
    ),
    SubmissionResponse.certificate => locale.historyResponseTitle(
      'certificate',
    ),
    SubmissionResponse.notice => locale.historyResponseTitle('notice'),
    SubmissionResponse.fulfilled => locale.historyResponseTitle('fulfilled'),
    SubmissionResponse.none ||
    SubmissionResponse.unknown => locale.historyResponseUnknown,
  };

  /// «Заявление о розыске · жалобу — до 16 октября»: документа нет
  /// в каталоге — без него.
  String? _responseSubtitle(
    AppLocalizations locale,
    Locale systemLocale,
    HistoryResponse response,
  ) {
    final due = response.appealDueAt;
    final parts = <String>[
      ?state.catalog?[response.templateId]?.title,
      if (due != null)
        locale.historyResponseAppeal(AppDateFormat.dayMonth(due, systemLocale)),
    ];

    return parts.isEmpty ? null : parts.join(_separator);
  }
}

const String _separator = ' · ';

String _dateTime(AppLocalizations locale, Locale systemLocale, DateTime at) {
  final local = at.toLocal();

  return locale.historyDateTime(
    AppDateFormat.dayMonth(local, systemLocale),
    AppDateFormat.time(local, systemLocale),
  );
}

/// Ход: свёрнут — суть, исход и число уточнений; раскрыт — дата, номер
/// хода и уточнения. Без уточнений не раскрывается.
class _TurnRow extends StatelessWidget {
  const _TurnRow({
    required this.turn,
    required this.state,
    required this.onEvent,
  });

  final HistoryTurn turn;
  final CaseHistoryState state;
  final ValueChanged<CaseHistoryEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final digest = turn.digest;
    final bank = state.bank;
    final lines = bank == null
        ? const <ClarificationLine>[]
        : [
            for (final clarification in turn.clarifications)
              ?ClarificationResolver.resolve(clarification, bank),
          ];
    final isExpandable = lines.isNotEmpty;
    // Одно число у свёрнутого и раскрытого: вопросы, которых нет в банке,
    // не показываются и не считаются. Банка нет — счётчик бэкенда
    // (ревью AG-0033).
    final count = bank == null ? digest.clarificationsCount : lines.length;
    final isExpanded = isExpandable && state.expanded.contains(turn.id);
    final planVersion = digest.planVersion;
    final hasAssumption = lines.any(
      (line) => line.answer is ClarificationUnknown,
    );

    return HistoryEventRow.icon(
      icon: AlgIcons.chatBubble,
      tone: HistoryEventTone.accent,
      title: digest.isFirst
          ? locale.historyTurnFirst
          : locale.historyTurnChanged,
      subtitle: isExpanded
          ? locale.historyTurnIndex(
              _dateTime(locale, Localizations.localeOf(context), turn.at),
              digest.index,
            )
          : _collapsed(locale, digest, count),
      trailing: isExpandable
          ? HistoryEventToggle(isExpanded: isExpanded)
          : null,
      details: isExpanded
          ? ClarificationList(
              title: locale.historyClarificationsTitle(lines.length),
              entries: <ClarificationEntry>[
                for (final line in lines)
                  ClarificationEntry(
                    question: line.question,
                    answer: _answer(locale, line.answer),
                  ),
              ],
              note: hasAssumption && planVersion != null
                  ? locale.historyAssumptionNote(planVersion)
                  : null,
            )
          : null,
      onTap: isExpandable
          ? () => onEvent(CaseHistoryTurnToggled(turn.id))
          : null,
    );
  }

  /// «Удержания прекратились · Таймаут · 3 уточнения» — что есть.
  static String? _collapsed(
    AppLocalizations locale,
    TurnDigest digest,
    int count,
  ) {
    final parts = <String>[
      ?digest.gist,
      ?_outcome(locale, digest),
      if (count > 0) locale.historyTurnClarifications(count),
    ];

    return parts.isEmpty ? null : parts.join(_separator);
  }

  /// Исход хода, кроме `ready`: о плане скажет событие версии.
  static String? _outcome(AppLocalizations locale, TurnDigest digest) =>
      switch (digest.status) {
        TurnStatus.processing => locale.historyTurnProcessing,
        TurnStatus.needInfo => locale.historyTurnNeedInfo,
        TurnStatus.stop => locale.historyTurnStop,
        TurnStatus.failed when digest.failureCode == TurnFailureCode.timeout =>
          locale.historyTurnTimeout,
        TurnStatus.failed => locale.historyTurnFailed,
        TurnStatus.cancelled => locale.historyTurnCancelled,
        TurnStatus.ready || TurnStatus.unknown => null,
      };

  static String _answer(AppLocalizations locale, ClarificationAnswer answer) =>
      switch (answer) {
        ClarificationLabels(:final labels) => labels.join(', '),
        ClarificationFollowUp(:final label, :final period) => switch (period) {
          null => label,
          YearPeriod(:final fromYear, toYear: null) =>
            locale.historyAnswerPeriodOpen(label, fromYear),
          YearPeriod(:final fromYear, :final toYear?) =>
            locale.historyAnswerPeriod(label, fromYear, toYear),
        },
        ClarificationUnknown() => locale.historyAnswerUnknown,
        ClarificationWithheld() => locale.historyAnswerWithheld,
        ClarificationUnavailable() => locale.historyAnswerUnavailable,
      };
}
