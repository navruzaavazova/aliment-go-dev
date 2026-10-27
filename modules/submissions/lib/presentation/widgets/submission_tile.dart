import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:submissions/domain/entities/submission_item.dart';
import 'package:submissions/presentation/bloc/my_submissions_bloc.dart';
import 'package:submissions/presentation/submission_card_mapper.dart';
import 'package:submissions/presentation/submission_card_view.dart';
import 'package:ui_kit/ui_kit.dart';

/// Карточка подачи в списке: строки — [SubmissionCardMapper], нажатия —
/// события экрана по `id` подачи. Подача без `id` (черновик анкеты до
/// сервера) не нажимается: правка и выход ей недоступны.
class SubmissionTile extends StatelessWidget {
  const SubmissionTile({
    required this.item,
    required this.onEvent,
    this.isReadOnly = false,
    super.key,
  });

  final SubmissionItem item;
  final ValueChanged<MySubmissionsEvent> onEvent;

  /// Дело завершено — карточка не открывает правку (AG-0031, Д-111).
  final bool isReadOnly;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final view = SubmissionCardMapper(
      locale,
      Localizations.localeOf(context),
    ).map(item, isReadOnly: isReadOnly);
    final id = item.submission.id;
    final status = view.status;
    final exitText = view.exitText;

    void send(MySubmissionsEvent Function(String id) event) {
      if (id != null) onEvent(event(id));
    }

    return SubmissionCard(
      title: view.title,
      subtitle: view.subtitle,
      status: status == null ? null : _StatusBadge(status),
      progress: view.progress,
      metaStart: view.metaStart,
      metaEnd: view.metaEnd,
      isMetaStartStrong: view.isMetaStartStrong,
      isMetaEndError: view.isMetaEndError,
      note: view.note,
      exit: exitText == null
          ? null
          : SubmissionCardExit(
              text: exitText,
              actionLabel: view.exitAction == SubmissionExitAction.open
                  ? locale.submissionsOpenExit
                  : null,
              onAction: id == null
                  ? null
                  : () => send(MySubmissionsExitTapped.new),
            ),
      primaryAction: view.exitAction == SubmissionExitAction.openComplaint
          ? AppButton(
              label: locale.submissionsOpenComplaint,
              onTap: id == null
                  ? null
                  : () => send(MySubmissionsExitTapped.new),
              size: ButtonSize.md50,
            )
          : null,
      link: switch (view.link) {
        SubmissionCardLink.none => null,
        SubmissionCardLink.responseArrived => TextLink(
          label: locale.submissionsResponseArrived,
          onTap: () => send(MySubmissionsResponseArrivedTapped.new),
        ),
        SubmissionCardLink.addDelivery => TextLink(
          label: locale.submissionsAddDelivery,
          onTap: () => send(MySubmissionsAddDeliveryTapped.new),
        ),
      },
      hasErrorBorder: view.hasErrorBorder,
      onTap: item.canEdit && !isReadOnly
          ? () => send(MySubmissionsCardTapped.new)
          : null,
    );
  }
}

/// Статус карточки: жёлтый бейдж срока или пилюля 28 тона.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status);

  final SubmissionStatusView status;

  @override
  Widget build(BuildContext context) => switch (status.kind) {
    SubmissionStatusKind.wait => WaitBadge(label: status.label),
    SubmissionStatusKind.error => StatusPill(
      label: status.label,
      tone: AlgStatusTone.deadEnd,
      size: StatusPillSize.s28,
    ),
    SubmissionStatusKind.neutral => StatusPill(
      label: status.label,
      tone: AlgStatusTone.inProgress,
      size: StatusPillSize.s28,
    ),
    SubmissionStatusKind.success => StatusPill(
      label: status.label,
      tone: AlgStatusTone.done,
      size: StatusPillSize.s28,
    ),
  };
}
