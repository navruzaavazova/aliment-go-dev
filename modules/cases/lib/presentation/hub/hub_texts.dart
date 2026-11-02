import 'package:alimony_core/alimony_core.dart';
import 'package:cases/domain/fact_sections.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/widgets.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

/// Факты дела → строки S3 (D68): сводка и секции. Здесь только подписи —
/// что заполнено, решает домен ([FactSections]).
abstract final class HubTexts {
  static String amount(BuildContext context, num value) =>
      context.locale.casesRubles(AmountInput.format(value.round()));

  static String date(BuildContext context, DateTime value) =>
      AppDateFormat.date(value, Localizations.localeOf(context));

  static String dayMonth(BuildContext context, DateTime value) =>
      AppDateFormat.dayMonth(value, Localizations.localeOf(context));

  /// Части подписи через « · »; пустые выпадают.
  static String? join(BuildContext context, List<String?> parts) {
    final present = [for (final part in parts) ?part];
    if (present.isEmpty) return null;

    return present.reduce(
      (first, second) => context.locale.casesJoin(first, second),
    );
  }

  static String? writType(BuildContext context, WritType? type) =>
      switch (type) {
        WritType.courtDecision => context.locale.casesWritList,
        WritType.courtOrder => context.locale.casesWritOrder,
        WritType.unknown || null => null,
      };

  static String enforcementStatus(
    BuildContext context,
    EnforcementStatus? status,
  ) => switch (status) {
    EnforcementStatus.active => context.locale.casesEnforcementActive,
    EnforcementStatus.notOpened => context.locale.casesEnforcementNotOpened,
    EnforcementStatus.closed => context.locale.casesEnforcementClosed,
    EnforcementStatus.unknown || null => context.locale.casesEnforcementUnknown,
  };

  /// Сводка наверху S3: должник, долг, производство («02 Дела»).
  static CaseSummaryValue debtValue(BuildContext context, Facts facts) {
    final debt = facts.debt;
    final value = debt?.amount;
    final at = debt?.calcDate;
    final locale = context.locale;

    if (value == null) {
      return CaseSummaryValue(
        value: '—',
        caption: locale.casesHubDebtUnknown,
        isMuted: true,
      );
    }

    return CaseSummaryValue(
      value: amount(context, value),
      caption: at == null
          ? locale.casesHubDebt
          : locale.casesHubDebtAt(dayMonth(context, at)),
    );
  }

  static CaseSummaryValue enforcementValue(BuildContext context, Facts facts) {
    final enforcement = facts.enforcement;
    final writ = facts.writ;
    final number = enforcement?.number;
    final type = writType(context, writ?.type);
    final issuedAt = writ?.issuedAt;
    final status = enforcement?.status;
    final isOpened =
        status == EnforcementStatus.active ||
        status == EnforcementStatus.closed;

    return CaseSummaryValue(
      value: enforcementStatus(context, status),
      caption: isOpened
          ? join(context, [
              if (number != null) context.locale.casesHubIpNumber(number),
              enforcement?.osp?.name,
            ])
          : type == null
          ? null
          : issuedAt == null
          ? type
          : context.locale.casesHubWritFrom(type, date(context, issuedAt)),
    );
  }

  static String? debtorSubtitle(BuildContext context, Facts facts) {
    final birth = facts.debtor?.birthDate;
    final region = facts.enforcement?.region;

    return join(context, [
      if (birth != null)
        context.locale.casesHubDebtorBorn(date(context, birth)),
      if (region != null) RuRegions.byCode(region)?.name,
    ]);
  }
}

/// Секция фактов в видимом виде.
class FactSectionTexts {
  const FactSectionTexts({
    required this.kind,
    required this.title,
    required this.isFilled,
    this.summary,
    this.entries = const [],
  });

  factory FactSectionTexts.of(
    BuildContext context,
    FactSectionKind kind,
    Facts facts,
    Catalog catalog,
  ) {
    final isFilled = FactSections.isFilled(kind, facts);

    return switch (kind) {
      FactSectionKind.parties => FactSectionTexts._parties(
        context,
        facts,
        isFilled,
      ),
      FactSectionKind.children => FactSectionTexts._children(
        context,
        facts,
        isFilled,
      ),
      FactSectionKind.writ => FactSectionTexts._writ(context, facts, isFilled),
      FactSectionKind.enforcement => FactSectionTexts._enforcement(
        context,
        facts,
        isFilled,
      ),
      FactSectionKind.submissions => FactSectionTexts._submissions(
        context,
        facts,
        catalog,
        isFilled,
      ),
    };
  }

  factory FactSectionTexts._parties(
    BuildContext context,
    Facts facts,
    bool isFilled,
  ) {
    final locale = context.locale;
    final debtor = facts.debtor?.fullName;

    return FactSectionTexts(
      kind: FactSectionKind.parties,
      title: locale.casesFactParties,
      isFilled: isFilled,
      summary: debtor == null ? null : locale.casesFactPartiesSummary(debtor),
      entries: [
        if (facts.creditor?.fullName case final creditor?)
          (locale.casesFactCreditor, creditor),
        if (debtor != null) (locale.casesFactDebtor, debtor),
        if (facts.debtor?.birthDate case final birth?)
          (locale.casesFactBirthDate, _date(context, birth)),
      ],
    );
  }

  factory FactSectionTexts._children(
    BuildContext context,
    Facts facts,
    bool isFilled,
  ) {
    final locale = context.locale;
    final children = facts.children;

    return FactSectionTexts(
      kind: FactSectionKind.children,
      title: locale.casesFactChildren,
      isFilled: isFilled,
      summary: children.isEmpty
          ? null
          : locale.casesFactChildrenSummary(children.length),
      entries: [
        for (final child in children)
          (child.fullName, _date(context, child.birthDate)),
      ],
    );
  }

  factory FactSectionTexts._writ(
    BuildContext context,
    Facts facts,
    bool isFilled,
  ) {
    final locale = context.locale;
    final writ = facts.writ;
    final type = HubTexts.writType(context, writ?.type);
    final issuedAt = writ?.issuedAt;

    return FactSectionTexts(
      kind: FactSectionKind.writ,
      title: locale.casesFactWrit,
      isFilled: isFilled,
      summary: type == null
          ? null
          : issuedAt == null
          ? type
          : locale.casesHubWritFrom(type, _date(context, issuedAt)),
      entries: [
        if (type != null) (locale.casesFactWritType, type),
        if (writ?.number case final number?) (locale.casesFactNumber, number),
        if (writ?.issuedBy case final issuedBy?)
          (locale.casesFactIssuedBy, issuedBy),
        if (issuedAt != null)
          (locale.casesFactIssuedAt, _date(context, issuedAt)),
      ],
    );
  }

  factory FactSectionTexts._enforcement(
    BuildContext context,
    Facts facts,
    bool isFilled,
  ) {
    final locale = context.locale;
    final enforcement = facts.enforcement;
    final number = enforcement?.number;
    final debt = facts.debt?.amount;
    final debtText = debt == null ? null : HubTexts.amount(context, debt);

    return FactSectionTexts(
      kind: FactSectionKind.enforcement,
      title: locale.casesFactEnforcement,
      isFilled: isFilled,
      summary: HubTexts.join(context, [
        if (number != null) locale.casesHubIpNumber(number),
        if (debtText != null) locale.casesJoin(locale.casesHubDebt, debtText),
      ]),
      entries: [
        (
          locale.casesFactStatus,
          HubTexts.enforcementStatus(context, enforcement?.status),
        ),
        if (number != null) (locale.casesFactIpNumber, number),
        if (enforcement?.osp?.name case final osp?) (locale.casesFactOsp, osp),
        if (enforcement?.bailiffName case final bailiff?)
          (locale.casesFactBailiff, bailiff),
        if (debtText != null) (locale.casesFactDebt, debtText),
        // Ветки «Не возбуждено» и «Окончено» (D73): только заполненное.
        if (enforcement?.writSent case final sent?)
          (
            locale.casesFactWritSent,
            sent ? locale.intakeAnswerYes : locale.intakeAnswerNo,
          ),
        if (_writChannel(context, enforcement?.writChannel) case final channel?)
          (locale.casesFactWritChannel, channel),
        if (enforcement?.writReceivedAt case final receivedAt?)
          (locale.casesFactWritReceivedAt, HubTexts.date(context, receivedAt)),
        if (_closedReason(context, enforcement?.closedReason)
            case final reason?)
          (locale.casesFactClosedReason, reason),
        if (_writLost(context, enforcement?.writLost) case final lost?)
          (locale.casesFactWritLost, lost),
        if (_yesNoUnknown(context, enforcement?.closingOrderOnHand)
            case final order?)
          (locale.casesFactClosingOrder, order),
      ],
    );
  }

  factory FactSectionTexts._submissions(
    BuildContext context,
    Facts facts,
    Catalog catalog,
    bool isFilled,
  ) {
    final locale = context.locale;
    final submissions = facts.submissions;

    return FactSectionTexts(
      kind: FactSectionKind.submissions,
      title: locale.casesFactSubmissions,
      isFilled: isFilled,
      summary: submissions.isEmpty
          ? null
          : locale.casesFactSubmissionsSummary(submissions.length),
      entries: [
        for (final submission in submissions)
          (
            catalog[submission.templateId]?.title ?? submission.templateId,
            _date(context, submission.submittedAt),
          ),
      ],
    );
  }

  final FactSectionKind kind;
  final String title;
  final bool isFilled;
  final String? summary;
  final List<(String, String)> entries;

  static String? _writChannel(BuildContext context, SubmissionChannel? value) =>
      switch (value) {
        SubmissionChannel.inPerson => context.locale.intakeWritChannelInPerson,
        SubmissionChannel.post => context.locale.intakeWritChannelPost,
        SubmissionChannel.unknown || null => null,
      };

  static String? _closedReason(BuildContext context, ClosedReason? value) =>
      switch (value) {
        ClosedReason.actualExecution =>
          context.locale.intakeClosedReasonActualExecution,
        ClosedReason.sentToEmployer =>
          context.locale.intakeClosedReasonSentToEmployer,
        ClosedReason.impossible => context.locale.intakeClosedReasonImpossible,
        ClosedReason.unknown => context.locale.intakeAnswerUnknown,
        null => null,
      };

  static String? _writLost(BuildContext context, WritLost? value) =>
      switch (value) {
        WritLost.bailiffs => context.locale.intakeWritLostBailiffs,
        WritLost.creditor => context.locale.intakeWritLostCreditor,
        WritLost.no => context.locale.intakeAnswerNo,
        WritLost.unknown || null => null,
      };

  static String? _yesNoUnknown(BuildContext context, YesNoUnknown? value) =>
      switch (value) {
        YesNoUnknown.yes => context.locale.intakeAnswerYes,
        YesNoUnknown.no => context.locale.intakeAnswerNo,
        YesNoUnknown.unknown => context.locale.intakeAnswerUnknown,
        null => null,
      };

  static String _date(BuildContext context, DateTime? value) =>
      value == null ? '—' : HubTexts.date(context, value);
}
