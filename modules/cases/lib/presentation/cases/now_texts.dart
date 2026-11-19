import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/presentation/cases/case_card_mapper.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Тексты «Сейчас» (AG-0030 SPEC §5, ANSWERS Д-96…Д-100; AG-0045 SPEC §3–4,
/// D78): строка дела, карточка, кнопка и подпись шита. Дело — отдельной
/// строкой [caseLabel], а не в начале пояснения; заголовки уровней 1–3 —
/// действие с глаголом, срок в заголовке — только срок жалобы уровня 2.
/// Иконка и стекло — у уровней 1–3, у 4–6 — `tint-primary` без иконки.
/// «Документ добавлен в план.» — только если выход в плане.
class NowTexts {
  const NowTexts({
    required this.caseLabel,
    required this.title,
    required this.text,
    required this.action,
    required this.short,
    required this.tone,
    required this.icon,
    required this.hasError,
  });

  factory NowTexts.of(BuildContext context, NowItem item) {
    final locale = context.locale;
    final dateLocale = Localizations.localeOf(context);
    String date(DateTime value) => AppDateFormat.dayMonth(value, dateLocale);

    final summary = item.summary;
    final action = item.action;
    final debtor = summary.digest.debtorShortName;
    final caseLabel = debtor == null
        ? item.caseTitle
        : locale.casesJoin(item.caseTitle, debtor);
    final counts = summary.digest.counts;
    final due = action?.dueAt;
    final short =
        CaseCardMapper(locale, dateLocale).mainLine(summary, item.state) ?? '';

    NowTexts build({
      required String title,
      required String? text,
      required String label,
      IconData icon = AlgIcons.error,
    }) => NowTexts(
      caseLabel: caseLabel,
      title: title,
      text: text,
      action: label,
      short: short,
      tone: item.kind.isUrgent ? NowCardTone.urgent : NowCardTone.regular,
      icon: icon,
      hasError: item.kind == CaseStateKind.overdue,
    );

    switch (item.kind) {
      case CaseStateKind.overdue:
        return build(
          title: locale.casesNowOverdueTitle,
          text: due == null
              ? locale.casesNowOverdueTextNoDate
              : locale.casesNowOverdueText(date(due)),
          label: locale.casesActionComplaint,
        );
      case CaseStateKind.appeal:
        final (title, text) = _appeal(locale, item.state, due, date);

        return build(
          title: title,
          text: action?.inPlan ?? false
              ? '$text ${locale.casesNowInPlan}'
              : text,
          label: locale.casesActionComplaint,
          icon: AlgIcons.markEmailUnread,
        );
      case CaseStateKind.stop:
        return build(
          title: locale.casesNowLawyerTitle,
          text: locale.casesNowLawyerText,
          label: locale.casesActionStop,
          icon: AlgIcons.gavel,
        );
      case CaseStateKind.needsFields:
        final count = action?.documents ?? counts.missingData;
        final ready = counts.readyToSubmit;

        return build(
          title: count > 0
              ? locale.casesNowMissingTitle(count)
              : locale.casesNowMissingTitleNoCount,
          text: ready > 0 ? locale.casesNowMissingReady(ready) : null,
          label: locale.casesActionFillIn,
        );
      case CaseStateKind.ready:
        final count = action?.documents ?? counts.readyToSubmit;

        return build(
          title: count > 0
              ? locale.casesNowSubmitTitle(count)
              : locale.casesNowReadyTitleNoCount,
          text: locale.casesNowSubmitText,
          label: locale.casesActionDownload,
        );
      case CaseStateKind.planStale:
        return build(
          title: locale.casesNowUpdateTitle,
          text: locale.casesNowUpdateText(
            date(CaseCardMapper.factsChangedAt(summary)),
          ),
          label: locale.casesActionUpdatePlan,
        );
      // В «Сейчас» только уровни 1–6 (`NowPicker`); сюда не попадаем.
      // В release — не падение S2, а строка карточки и S3 по нажатию,
      // как в `CasesBloc._onNowAction`.
      case CaseStateKind.analyzing ||
          CaseStateKind.awaitingReply ||
          CaseStateKind.draft:
        assert(false, 'В «Сейчас» только уровни 1–6 — NowPicker');

        return build(title: short, text: null, label: locale.casesHubOpenPlan);
    }
  }

  /// Заголовок и текст выхода — по [CaseState.appealVariant], тому же
  /// правилу, что подпись карточки (Д-96, Д-97). Срок жалобы — в заголовке,
  /// у истёкшего — в пояснении (AG-0045 SPEC §3).
  static (String, String) _appeal(
    AppLocalizations locale,
    CaseState state,
    DateTime? due,
    String Function(DateTime) date,
  ) => switch ((state.appealVariant, due)) {
    (AppealVariant.expired, final value?) => (
      locale.casesNowExpiredTitle,
      locale.casesNowExpiredText(date(value)),
    ),
    (AppealVariant.formalReply, _) => (
      locale.casesNowFormalReplyTitle,
      locale.casesNowFormalReplyText,
    ),
    (AppealVariant.ruling, final value?) => (
      locale.casesNowRulingTitle(date(value)),
      locale.casesNowRulingText,
    ),
    (AppealVariant.refusal, final value?) => (
      locale.casesNowRefusalTitle(date(value)),
      locale.casesNowRefusalText,
    ),
    _ => (locale.casesNowNoDeadlineTitle, locale.casesNowNoDeadlineText),
  };

  /// Строка дела «{дело} · {должник}»: своё название `custom_title`, если
  /// есть; должника нет — только название (AG-0045 SPEC §2 п. 1).
  final String caseLabel;

  final String title;

  /// Пояснение; `null` — «Нужны данные» без готовых документов.
  final String? text;

  final String action;

  /// Подпись карточки шита «Ещё N дел» — главная строка без должника (П-5).
  final String short;

  final NowCardTone tone;

  /// Иконка у [NowCardTone.urgent]: `error`, `markEmailUnread`, `gavel`.
  final IconData icon;

  /// Срок вышел: подпись `error` и граница `borderError` в шите.
  final bool hasError;
}
