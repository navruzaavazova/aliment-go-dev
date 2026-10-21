import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/entities/now_kind.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Подписи повода «Сейчас» (D68): карточка, кнопка и короткая подпись шита.
/// Тексты уровней 2, 3, 5, 6 — черновики (⏳ Q61).
class NowTexts {
  const NowTexts({
    required this.title,
    required this.text,
    required this.action,
    required this.short,
    required this.tone,
  });

  factory NowTexts.of(BuildContext context, NowItem item) {
    final locale = context.locale;
    final caseTitle = item.caseTitle ?? locale.casesDraftTitle;
    final due = item.action?.dueAt;
    final date = due == null
        ? null
        : AppDateFormat.dayMonth(due, Localizations.localeOf(context));
    final count = item.action?.documents;

    return switch (item.kind) {
      NowKind.responseOverdue => NowTexts(
        title: locale.casesNowOverdueTitle,
        text: date == null
            ? locale.casesNowOverdueTextNoDate(caseTitle)
            : locale.casesNowOverdueText(caseTitle, date),
        action: locale.casesActionComplaint,
        short: locale.casesShortOverdue,
        tone: NowCardTone.urgent,
      ),
      NowKind.appealRunning => NowTexts(
        title: date == null
            ? locale.casesNowAppealTitleNoDate
            : locale.casesNowAppealTitle(date),
        text: locale.casesNowAppealText(caseTitle),
        action: locale.casesActionComplaint,
        short: date == null
            ? locale.casesShortAppealNoDate
            : locale.casesShortAppeal(date),
        tone: NowCardTone.urgent,
      ),
      NowKind.stop => NowTexts(
        title: locale.casesNowStopTitle,
        text: locale.casesNowStopText(caseTitle),
        action: locale.casesActionStop,
        short: locale.casesShortStop,
        tone: NowCardTone.urgent,
      ),
      NowKind.missingData => NowTexts(
        title: count == null
            ? locale.casesNowMissingTitleNoCount
            : locale.casesNowMissingTitle(count),
        text: locale.casesNowMissingText(caseTitle),
        action: locale.casesActionFillIn,
        short: count == null
            ? locale.casesShortMissingNoCount
            : locale.casesShortMissing(count),
        tone: NowCardTone.regular,
      ),
      NowKind.intakeUnfinished => NowTexts(
        title: locale.casesNowIntakeTitle,
        text: locale.casesNowIntakeText,
        action: locale.casesActionContinue,
        short: locale.casesShortIntake,
        tone: NowCardTone.regular,
      ),
      NowKind.readyToSubmit => NowTexts(
        title: count == null
            ? locale.casesNowReadyTitleNoCount
            : locale.casesNowReadyTitle(count),
        text: locale.casesNowReadyText(caseTitle),
        action: locale.casesActionDownload,
        short: count == null
            ? locale.casesShortReadyNoCount
            : locale.casesShortReady(count),
        tone: NowCardTone.regular,
      ),
      NowKind.planStale => NowTexts(
        title: locale.casesNowStaleTitle,
        text: locale.casesNowStaleText(caseTitle),
        action: locale.casesActionUpdatePlan,
        short: locale.casesShortStale,
        tone: NowCardTone.regular,
      ),
    };
  }

  final String title;
  final String text;
  final String action;

  /// Подпись карточки шита «Ещё N дел» (Д-82).
  final String short;

  final NowCardTone tone;

  bool get isUrgent => tone == NowCardTone.urgent;
}
