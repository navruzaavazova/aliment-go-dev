import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/submission_form/submission_labels.dart';
import 'package:intake/presentation/submissions/bloc/submissions_bloc.dart';
import 'package:intake/presentation/submissions/submission_response_label.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.5 (s45-list-spec §2): пусто — `EmptyState search` по центру
/// и «Ничего не подавали — к ситуации»; список — подзаголовок, карточка
/// подач, «Добавить подачу» под ней и «К описанию ситуации».
///
/// Выбор документа и форма подачи открываются поверх анкеты; их итог
/// уходит в блок, а он пишет черновик.
class SubmissionsView extends StatefulWidget {
  const SubmissionsView({required this.router, super.key});

  final IntakeFlowRouter router;

  @override
  State<SubmissionsView> createState() => _SubmissionsViewState();
}

class _SubmissionsViewState extends State<SubmissionsView>
    with AddEventStateful<SubmissionsView, SubmissionsBloc, SubmissionsEvent> {
  /// Полей на шаге нет — прокручивать к ошибке некуда.
  final IntakeFieldKeys _noFields = IntakeFieldKeys();

  Future<void> _add() async {
    final result = await widget.router.addSubmission(context);
    if (result != null && mounted) {
      add(SubmissionsFormFinishedEvent(result: result));
    }
  }

  Future<void> _edit(int index) async {
    final args = context.read<SubmissionsBloc>().state.editArgsAt(index);
    final result = await widget.router.editSubmission(context, args);
    if (result != null && mounted) {
      add(SubmissionsFormFinishedEvent(result: result, index: index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<SubmissionsBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        step: IntakeStep.submissions,
        keys: _noFields,
      ),
      child: BlocBuilder<SubmissionsBloc, SubmissionsState>(
        builder: (context, state) => IntakeStepChromeReporter(
          step: IntakeStep.submissions,
          isSaving: state.isSaving,
          action: state.hasSubmissions
              ? IntakeAction.toSituation
              : IntakeAction.toSituationEmpty,
          onSubmit: () => add(const SubmissionsSubmittedEvent()),
          child: switch (state) {
            SubmissionsState(isLoadingCatalog: true) => Center(
              child: Spinner(color: context.alg.primary),
            ),
            SubmissionsState(hasSubmissions: true) => IntakeStepBody(
              children: <Widget>[
                Text(
                  locale.intakeSubmissionsListSubtitle,
                  style: AlgTypography.secondary.copyWith(
                    color: context.alg.onSurfaceVariant,
                  ),
                ),
                _SubmissionList(
                  state: state,
                  onTap: (index) => unawaited(_edit(index)),
                ),
                AppButton(
                  label: locale.intakeSubmissionsAdd,
                  onTap: () => unawaited(_add()),
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.md50,
                  leading: AlgIcons.add,
                ),
              ],
            ),
            _ => IntakeStepBody(
              isCentered: true,
              children: <Widget>[
                EmptyState(
                  title: locale.intakeSubmissionsEmptyTitle,
                  text: locale.intakeSubmissionsEmptyText,
                  actionLabel: locale.intakeSubmissionsAdd,
                  onAction: () => unawaited(_add()),
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}

/// Карточка подач: строки в порядке добавления, между ними волосяная
/// линия с отступом под текст.
class _SubmissionList extends StatelessWidget {
  const _SubmissionList({required this.state, required this.onTap});

  /// Линия начинается под текстом: поле строки + иконка + зазор.
  static const double _dividerIndent =
      _SubmissionRow.padding + AlgShapes.iconSm + _SubmissionRow.gap;

  final SubmissionsState state;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => GlassPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children:
          <Widget>[
            for (final (index, submission) in state.submissions.indexed)
              _SubmissionRow(
                submission: submission,
                item: state.itemOf(submission),
                onTap: () => onTap(index),
              ),
          ].divider(
            Padding(
              padding: const EdgeInsets.only(left: _dividerIndent),
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: context.alg.hairline),
              ),
            ),
          ),
    ),
  );
}

/// Строка подачи: документ, канал и дата, пилюля ответа, `chevron_right`.
/// Нажимается целиком — форма правки.
class _SubmissionRow extends StatelessWidget {
  const _SubmissionRow({
    required this.submission,
    required this.item,
    required this.onTap,
  });

  static const double padding = 14;
  static const double gap = 12;

  static const EdgeInsets _insets = EdgeInsets.symmetric(
    horizontal: padding,
    vertical: 12,
  );
  static const double _subtitleGap = 3;
  static const double _pillGap = 6;

  final Submission submission;
  final CatalogItem? item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final colors = context.alg;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
          child: Padding(
            padding: _insets,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  AlgIcons.description,
                  size: AlgShapes.iconSm,
                  color: colors.onSurfaceMuted,
                ),
                const SizedBox(width: gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        SubmissionLabels.documentTitle(
                          locale,
                          templateId: submission.templateId,
                          item: item,
                        ),
                        style: AlgTypography.rowStrong.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: _subtitleGap),
                      Text(
                        submission.channelLabel(locale),
                        style: AlgTypography.caption.copyWith(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                      const SizedBox(height: _pillGap),
                      StatusPill(
                        label: submission.responseLabel(locale),
                        tone: submission.responseTone,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: gap),
                Icon(
                  AlgIcons.chevronRight,
                  size: AlgShapes.iconSm,
                  color: colors.onSurfaceMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
