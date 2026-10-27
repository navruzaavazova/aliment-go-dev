import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/services/document_links.dart';
import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:documents/presentation/widgets/document_fields_form.dart';
import 'package:documents/presentation/widgets/document_passport_card.dart';
import 'package:documents/router/document_router.dart';
import 'package:flutter/material.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

/// S9 · Документ (SPEC AG-0021): пилюля статуса и название, паспорт,
/// дозаполнение, «Сформировать документ»; собранный — «Поделиться»
/// и «Скачать .docx»; без шаблона — «Шаблона пока нет», без кнопок.
///
/// Собранный — плашка «Отметить» (AG-0022); подан — S9-submitted: пилюля
/// «ПОДАНО ДД.ММ.ГГГГ», «Подано» и «Ответ до» в паспорте, ссылка
/// «Отметить ещё раз».
///
/// Пока собирается, поля и «Назад» заблокированы. Ошибки сборки
/// и скачивания — тосты над липкой панелью, введённое остаётся.
///
/// Плашки над группами полей — по `notice` (D65): инструкция ГУФССП
/// с «Открыть сайт» ([links]) и «Попадёт только в этот документ».
class DocumentView extends StatefulWidget {
  const DocumentView({required this.router, required this.links, super.key});

  final DocumentRouter router;
  final DocumentLinks links;

  @override
  State<DocumentView> createState() => _DocumentViewState();
}

class _DocumentViewState extends State<DocumentView>
    with AddEventStateful<DocumentView, DocumentBloc, DocumentEvent> {
  /// Липкая панель: тосты встают над ней.
  final GlobalKey _actionsKey = GlobalKey();

  /// «Поделиться» — якорь share sheet на iPad.
  final GlobalKey _shareKey = GlobalKey();

  /// Текст полей живёт в контроллерах экрана; блок получает правки.
  final Map<String, TextEditingController> _controllers = {};

  TextEditingController _controllerOf(String field) =>
      _controllers.putIfAbsent(field, TextEditingController.new);

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onCommand(BuildContext context, DocumentCommand command) {
    switch (command) {
      case DocumentCloseCommand(:final changed):
        widget.router.back(context, changed: changed);
      case DocumentOpenMarkCommand(:final target, :final item):
        unawaited(_mark(context, target, item));
      case DocumentOpenSubmissionsCommand(:final caseTitle):
        unawaited(_openSubmissions(context, caseTitle));
      case DocumentFieldsResetCommand(:final fields):
        for (final field in fields) {
          _controllers[field]?.clear();
        }
      case final DocumentToastCommand toast:
        _toastOf(context, toast).show(
          context,
          position: ToastPosition.bottom,
          bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
        );
    }
  }

  Future<void> _openSubmissions(BuildContext context, String caseTitle) async {
    final changed = await widget.router.openSubmissions(
      context,
      target: context.read<DocumentBloc>().state.target,
      caseTitle: caseTitle,
    );
    if (mounted) add(DocumentSubmissionsClosed(changed: changed));
  }

  /// Форма отметки поверх S9; итог — в блок, «назад» — тоже: ничего.
  Future<void> _mark(
    BuildContext context,
    DocumentTarget target,
    CatalogItem item,
  ) async {
    final outcome = await widget.router.markSubmission(
      context,
      target: target,
      item: item,
    );
    if (mounted) add(DocumentMarkFinished(outcome));
  }

  Toast _toastOf(BuildContext context, DocumentToastCommand toast) {
    final locale = context.locale;

    return switch (toast) {
      DocumentMarkedToast(:final dueDate, :final isDecision) => Toast(
        icon: AlgIcons.checkCircle,
        tone: ToastTone.success,
        text: switch (dueDate) {
          null => locale.documentMarkedToastNoDate,
          final date => switch (AppDateFormat.dayMonth(
            date,
            Localizations.localeOf(context),
          )) {
            final day when isDecision => locale.documentMarkedToastDecision(
              day,
            ),
            final day => locale.documentMarkedToast(day),
          },
        },
      ),
      DocumentCaseArchivedToast() => Toast(
        icon: AlgIcons.error,
        tone: ToastTone.error,
        text: locale.commonCaseArchivedElsewhere,
      ),
      DocumentBuildFailedToast() => Toast(
        icon: AlgIcons.cloudOff,
        text: locale.documentBuildFailed,
        tone: ToastTone.error,
        actionLabel: locale.commonRetry,
        onAction: () => add(const DocumentBuildTapped()),
      ),
      DocumentFileFailedToast(:final retry) => Toast(
        icon: AlgIcons.error,
        text: locale.documentFileFailed,
        tone: ToastTone.error,
        actionLabel: locale.commonRetry,
        onAction: () => add(switch (retry) {
          DocumentFileAction.download => const DocumentDownloadTapped(),
          DocumentFileAction.share => DocumentShareTapped(
            origin: _shareOrigin(),
          ),
        }),
      ),
    };
  }

  /// Прямоугольник кнопки «Поделиться» на экране.
  Rect? _shareOrigin() {
    final box = _shareKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;

    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<DocumentBloc, DocumentCommand>(
        listener: _onCommand,
        child: BlocBuilder<DocumentBloc, DocumentState>(
          builder: (context, state) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) add(const DocumentBackTapped());
            },
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SafeArea(
                    bottom: false,
                    child: ScreenHeader(
                      title: context.locale.documentTitle,
                      subtitle: _subtitle(context, state),
                      onLeadingTap: state.phase == DocumentPhase.building
                          ? null
                          : () => add(const DocumentBackTapped()),
                    ),
                  ),
                  Expanded(
                    child: switch ((state.phase, state.passport)) {
                      (DocumentPhase.loading, _) => Center(
                        child: Spinner(color: context.alg.primary),
                      ),
                      (DocumentPhase.loadError, _) => _LoadError(
                        canRetry: state.canRetry,
                        onEvent: add,
                      ),
                      (_, final passport?) => _DocumentContent(
                        state: state,
                        passport: passport,
                        controllerOf: _controllerOf,
                        onEvent: add,
                        onOpenRegionSite: (site) =>
                            unawaited(widget.links.openRegionSite(site)),
                      ),
                      (_, null) => const SizedBox.shrink(),
                    },
                  ),
                  KeyedSubtree(
                    key: _actionsKey,
                    child: _DocumentActions(
                      state: state,
                      shareKey: _shareKey,
                      onShare: () =>
                          add(DocumentShareTapped(origin: _shareOrigin())),
                      onEvent: add,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  static String _subtitle(BuildContext context, DocumentState state) {
    final locale = context.locale;
    final target = state.target;
    final number = target.stepNumber;
    final title = target.stepTitle;
    final caseTitle = state.caseTitle;
    // «Из каталога» (AG-0023) — шага нет, шапка — дело.
    if (target.isFromCatalog && caseTitle != null) return caseTitle;

    return number != null && title != null
        ? locale.documentSubtitle(number, title)
        : locale.documentSubtitleNoStep;
  }
}

/// Липкая панель: дозаполнение — «Сформировать документ» (выключена, пока
/// пусто обязательное поле), собранный — «Поделиться» + «Скачать .docx»;
/// без шаблона и на ошибке — нет.
class _DocumentActions extends StatelessWidget {
  const _DocumentActions({
    required this.state,
    required this.shareKey,
    required this.onShare,
    required this.onEvent,
  });

  final DocumentState state;

  /// «Поделиться» — якорь share sheet на iPad.
  final GlobalKey shareKey;
  final VoidCallback onShare;
  final ValueChanged<DocumentEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    switch (state.phase) {
      case DocumentPhase.fill || DocumentPhase.building:
        final canBuild = state.canBuild;

        return StickyActionBar(
          action: AppButton(
            label: locale.documentBuild,
            // Выключенная — тот же `primaryGlow` без действия: главное
            // действие панели другим не бывает (кит, правило 4).
            onTap: canBuild ? () => onEvent(const DocumentBuildTapped()) : null,
            variant: ButtonVariant.primaryGlow,
            isLoading: state.phase == DocumentPhase.building,
          ),
        );
      case DocumentPhase.ready:
        final action = state.fileAction;

        return StickyActionBar(
          companion: AppButton(
            key: shareKey,
            label: locale.documentShare,
            onTap: onShare,
            variant: ButtonVariant.secondary,
            isLoading: action == DocumentFileAction.share,
            isEnabled: action == null,
          ),
          action: AppButton(
            label: locale.documentDownload,
            onTap: () => onEvent(const DocumentDownloadTapped()),
            // Подан — главное действие выполнено: пара `secondary` без
            // `primaryGlow` (правило 4, AG-0023 SPEC §7).
            variant: state.isSubmitted
                ? ButtonVariant.secondary
                : ButtonVariant.primaryGlow,
            leading: AlgIcons.download,
            isLoading: action == DocumentFileAction.download,
            isEnabled: action == null,
          ),
        );
      case DocumentPhase.loading ||
          DocumentPhase.loadError ||
          DocumentPhase.wait:
        return const SizedBox.shrink();
    }
  }
}

/// Не открылось: с «Повторить» или — дела или шаблона нет — только назад.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.canRetry, required this.onEvent});

  final bool canRetry;
  final ValueChanged<DocumentEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Center(
      child: SingleChildScrollView(
        child: EmptyState(
          illustration: EmptyKind.offline,
          title: locale.documentLoadErrorTitle,
          text: canRetry
              ? locale.documentLoadErrorText
              : locale.documentLoadErrorGoneText,
          actionLabel: canRetry
              ? locale.commonRetry
              : locale.documentBackToPlan,
          onAction: () => onEvent(
            canRetry ? const DocumentRequested() : const DocumentBackTapped(),
          ),
          secondaryLabel: canRetry ? locale.documentBackToPlan : null,
          onSecondary: canRetry
              ? () => onEvent(const DocumentBackTapped())
              : null,
        ),
      ),
    );
  }
}

/// Лента S9: пилюля и название, паспорт, поля или «Шаблона пока нет».
class _DocumentContent extends StatelessWidget {
  const _DocumentContent({
    required this.state,
    required this.passport,
    required this.controllerOf,
    required this.onEvent,
    required this.onOpenRegionSite,
  });

  final DocumentState state;
  final DocumentPassport passport;
  final TextEditingController Function(String field) controllerOf;
  final ValueChanged<DocumentEvent> onEvent;
  final ValueChanged<Uri> onOpenRegionSite;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final phase = state.phase;
    final isWaiting = phase == DocumentPhase.wait;
    // Поля видны и после сборки: правка возвращает дозаполнение (SPEC §4).
    // Открылся сразу собранным — полей нет.
    final hasForm = !isWaiting && state.fields.isNotEmpty;

    return SingleChildScrollView(
      padding: AlgLayout.scrollPadding.copyWith(bottom: AlgLayout.screenGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _TitleBlock(state: state, title: passport.title),
          DocumentPassportCard(
            passport: passport,
            isWaiting: isWaiting,
            submission: state.isSubmitted ? state.submission : null,
            submissionDue: state.submissionDue,
          ),
          if (hasForm)
            DocumentFieldsForm(
              fields: state.fields,
              problems: state.problems,
              controllerOf: controllerOf,
              onChanged: (field, text) =>
                  onEvent(DocumentFieldChanged(field: field, text: text)),
              isLocked: phase == DocumentPhase.building,
              isFieldLocked: state.isFieldLocked,
              regionSite: state.regionSite,
              onOpenRegionSite: onOpenRegionSite,
            ),
          if (hasForm && state.isPii)
            InfoBanner(
              icon: AlgIcons.lock,
              text: locale.documentPiiBanner,
              tone: BannerTone.surface,
            ),
          if (isWaiting) const _WaitCard(),
          if (state.canMark)
            InfoBanner(
              icon: AlgIcons.eventAvailable,
              text: _markBannerText(locale, state),
              actionLabel: locale.documentMark,
              onAction: () => onEvent(const DocumentMarkTapped()),
            ),
          if (state.isSubmitted && !state.target.isFromSubmissions)
            InfoBanner(
              icon: AlgIcons.schedule,
              text: locale.documentSubmissionsBanner,
              actionLabel: locale.documentSubmissionsOpen,
              onAction: () => onEvent(const DocumentSubmissionsTapped()),
            ),
          // Завершённое дело — без «Отметить» (Д-111).
          if (state.isSubmitted && !state.isReadOnly)
            TextLink(
              label: locale.documentMarkAgain,
              onTap: () => onEvent(const DocumentMarkTapped()),
            ),
        ].divider(const SizedBox(height: AlgLayout.screenGap)),
      ),
    );
  }

  /// Текст плашки «Отметить» по сроку шага (SPEC AG-0023 §6.1).
  static String _markBannerText(AppLocalizations locale, DocumentState state) {
    final days = state.target.deadline?.value;

    return switch (state.markBanner) {
      MarkBannerKind.workingDays when days != null => locale.documentMarkBanner(
        days,
      ),
      MarkBannerKind.calendarDays when days != null =>
        locale.documentMarkBannerCalendar(days),
      MarkBannerKind.noDeadline => locale.documentMarkBannerNoDeadline,
      _ => locale.documentMarkBannerNoDays,
    };
  }
}

/// Пилюля статуса над названием документа (SPEC §1).
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.state, required this.title});

  final DocumentState state;
  final String title;

  static const double _titleGap = 10;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final submission = state.submission;
    final pill = switch (state.phase) {
      DocumentPhase.ready when state.isSubmitted && submission != null =>
        StatusPill(
          label: locale.documentPillSubmitted(
            AppDateFormat.date(
              submission.submittedAt,
              Localizations.localeOf(context),
            ),
          ),
          tone: AlgStatusTone.done,
          size: StatusPillSize.s28,
          icon: AlgIcons.checkCircle,
        ),
      DocumentPhase.ready => StatusPill(
        label: locale.documentPillReady,
        tone: AlgStatusTone.done,
        size: StatusPillSize.s28,
        icon: AlgIcons.checkCircle,
      ),
      DocumentPhase.wait => StatusPill(
        label: locale.documentPillWait,
        tone: AlgStatusTone.inProgress,
        size: StatusPillSize.s28,
      ),
      _ when state.missingCount > 0 => StatusPill(
        label: locale.documentPillMissing(state.missingCount),
        tone: AlgStatusTone.needsUser,
        size: StatusPillSize.s28,
      ),
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ?pill,
        if (pill != null) const SizedBox(height: _titleGap),
        Text(
          title,
          style: AlgTypography.h1.copyWith(color: context.alg.onSurface),
        ),
      ],
    );
  }
}

/// S9-wait: шаблон ещё проверяет юрист (SPEC §7).
class _WaitCard extends StatelessWidget {
  const _WaitCard();

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final colors = context.alg;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            locale.documentWaitTitle,
            style: AlgTypography.rowStrong.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: _gap),
          Text(
            locale.documentWaitText,
            style: AlgTypography.secondary.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
