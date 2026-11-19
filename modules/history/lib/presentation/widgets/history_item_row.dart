import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:ui_kit/ui_kit.dart';

/// Строка события S10 по виду (SPEC AG-0046 §2, D79):
///
/// | Событие | Слева | Заголовок | Подпись | Нажатие |
/// |---|---|---|---|---|
/// | создание | точка | Дело создано | дата и время | — |
/// | версия плана 1 | точка `primary` | План составлен | шагов · документов | S8 / S8 в архиве |
/// | версия плана > 1 | точка `primary` | План обновлён | шагов · документов | S8 / S8 в архиве |
/// | подачи дня | `event_available`, success | Поданы документы (N шт.) / Подан 1 документ | Лично · Почтой · Лично и почтой | «Мои подачи» |
/// | ответ | `mark_email_unread`, error у отказа и отписки | Получен … по виду | документ · срок жалобы | «Мои подачи» |
/// | документ (D80) | `description`, accent | Подготовлен документ «…» / Подготовлен документ | — | S9 |
/// | набор документов (D80) | `description`, accent | Подготовлены документы (N шт.) | — | S8 |
///
/// Ходов разбора нет: их убирает `HistoryTimeline.days`. Пилюли «Текущая»
/// нет — текущая версия плана — верхнее событие плана в ленте.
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
      // В ленту не попадает: ходы убирает `HistoryTimeline.days`.
      HistoryTurn() => const SizedBox.shrink(),
      final HistoryPlanVersion plan => HistoryEventRow.dot(
        title: plan.version == 1
            ? locale.historyPlanCreated
            : locale.historyPlanUpdated,
        subtitle: locale.historyPlanMetrics(
          locale.historyPlanSteps(plan.stepsCount),
          locale.historyPlanDocuments(plan.documentsCount),
        ),
        isPrimary: true,
        trailing: const HistoryEventChevron(),
        onTap: () => onEvent(CaseHistoryPlanTapped(plan.id)),
      ),
      HistorySubmission(:final count, :final channels) => HistoryEventRow.icon(
        icon: AlgIcons.eventAvailable,
        tone: HistoryEventTone.success,
        title: locale.historySubmissionTitle(count),
        subtitle: _channels(locale, channels),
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
      final HistoryDocumentsPrepared prepared => HistoryEventRow.icon(
        icon: AlgIcons.description,
        tone: HistoryEventTone.accent,
        title: _preparedTitle(locale, prepared.templateIds),
        trailing: const HistoryEventChevron(),
        onTap: () => onEvent(CaseHistoryDocumentTapped(prepared.id)),
      ),
    };
  }

  /// Один документ — с названием из каталога, без названия — без него;
  /// набор — числом.
  String _preparedTitle(AppLocalizations locale, List<String> templateIds) {
    if (templateIds.length > 1) {
      return locale.historyDocumentsPrepared(templateIds.length);
    }

    final title = state.catalog?[templateIds.single]?.title;

    return title == null
        ? locale.historyDocumentPreparedUntitled
        : locale.historyDocumentPrepared(title);
  }

  /// «Лично», «Почтой» или «Лично и почтой»; `unknown` в подпись не идёт,
  /// известных каналов нет — подписи нет.
  static String? _channels(
    AppLocalizations locale,
    Set<SubmissionChannel> channels,
  ) {
    final inPerson = channels.contains(SubmissionChannel.inPerson);
    final post = channels.contains(SubmissionChannel.post);

    return switch ((inPerson, post)) {
      (true, true) => locale.historySubmissionBoth,
      (true, false) => locale.historySubmissionInPerson,
      (false, true) => locale.historySubmissionPost,
      (false, false) => null,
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
