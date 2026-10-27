import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_due_caption.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:intake/presentation/submission_form/submission_labels.dart';
import 'package:intake/router/submission_form_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Форма подачи S4.5b (SPEC §3–§6): ДОКУМЕНТ · КАК ПОДАВАЛИ · ЧТО ПОЛУЧИЛИ
/// В ОТВЕТ и липкая «Сохранить подачу». При правке под кнопкой —
/// «Удалить подачу».
///
/// Из плана (SPEC AG-0022 §1): шапка «Отметить подачу» · «Шаг N · …»,
/// документ без «Изменить» с подписью «Из плана · шаг N», ответа нет,
/// под датой — подпись срока. Пока подача пишется, поля выключены,
/// кнопка в загрузке, «назад» не действует.
///
/// Из «Мои подачи» (AG-0023): шапка «Подача · Мои подачи»; в правке
/// подпись срока из трека, «Ответ пришёл — отметить» прокручивает к блоку
/// ответа, «Добавить дату вручения» ставит фокус на дату вручения.
///
/// Реквизиты ответа для жалобы (AG-0026, D65): почтой под датами —
/// «Почтовый идентификатор»; под «Дата ответа» — «Вид ответа» чипами
/// и «Суть ответа» листом `OptionSheet` при отписке и отказе, «Номер
/// документа» при любом ответе, текст сути при «Иное». Все необязательны.
///
/// Отступления от макета (⏳ дизайнеру): у документа нет подписи группы
/// каталога — названий групп в каталоге нет, только коды; «Удалить
/// подачу» — подпись-ссылка липкой панели цвета `accentText`, а не `error`.
class SubmissionFormView extends StatefulWidget {
  const SubmissionFormView({required this.router, super.key});

  final SubmissionFormRouter router;

  @override
  State<SubmissionFormView> createState() => _SubmissionFormViewState();
}

class _SubmissionFormViewState extends State<SubmissionFormView>
    with
        AddEventStateful<
          SubmissionFormView,
          SubmissionFormBloc,
          SubmissionFormEvent
        > {
  final IntakeFieldKeys _keys = IntakeFieldKeys();

  /// Липкая панель: тосты встают над ней.
  final GlobalKey _actionsKey = GlobalKey();
  final Map<SubmissionField, TextEditingController> _controllers =
      <SubmissionField, TextEditingController>{};

  /// Фокус даты вручения — для «Добавить дату вручения».
  final FocusNode _deliveredAtFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final source = context.read<SubmissionFormBloc>().state.source;
    if (source is CaseEditSource && source.focus != SubmissionFormFocus.none) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_applyFocus(source.focus)),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _deliveredAtFocus.dispose();
    super.dispose();
  }

  Future<void> _applyFocus(SubmissionFormFocus focus) async {
    if (!mounted) return;

    switch (focus) {
      case SubmissionFormFocus.response:
        await _keys.reveal(context, SubmissionField.response);
      case SubmissionFormFocus.deliveredAt:
        await _keys.reveal(context, SubmissionField.deliveredAt);
        if (mounted) _deliveredAtFocus.requestFocus();
      case SubmissionFormFocus.none:
        break;
    }
  }

  TextEditingController _controllerOf(SubmissionField field) =>
      _controllers.putIfAbsent(
        field,
        () => TextEditingController(
          text: context.read<SubmissionFormBloc>().state.form.textOf(field),
        ),
      );

  Future<void> _pickEssence(ResponseEssence? current) async {
    final locale = context.locale;
    final essence = await OptionSheet<ResponseEssence>(
      title: locale.intakeSubmissionEssenceSheetTitle,
      options: <(ResponseEssence, String)>[
        for (final essence in SubmissionForm.essences)
          (essence, SubmissionLabels.essence(locale, essence)),
      ],
      selected: current,
      closeSemanticsLabel: locale.intakeSubmissionEssenceClose,
    ).show(context);
    if (essence != null && mounted) {
      add(SubmissionFormEssenceSelectedEvent(essence));
    }
  }

  Future<void> _changeDocument(String currentId) async {
    final item = await widget.router.changeDocument(
      context,
      currentId: currentId,
    );
    if (item != null && mounted) add(SubmissionFormDocumentChangedEvent(item));
  }

  Future<void> _onCommand(
    BuildContext context,
    SubmissionFormCommand command,
  ) async {
    switch (command) {
      case SubmissionFormScrollToFieldCommand(:final field):
        await _keys.reveal(context, field);
      case SubmissionFormConfirmDeleteCommand():
        final state = context.read<SubmissionFormBloc>().state;
        final title = SubmissionLabels.documentTitle(
          context.locale,
          templateId: state.form.templateId,
          item: state.form.item,
        );
        final source = state.source;
        final isConfirmed = source is CaseEditSource
            ? await widget.router.confirmCaseDelete(
                context,
                title: title,
                submittedAt: source.submission.submittedAt,
                hasExitInPlan: source.track?.exitInPlan ?? false,
              )
            : await widget.router.confirmDelete(context, title: title);
        if (isConfirmed && mounted) {
          add(const SubmissionFormDeleteConfirmedEvent());
        }
      case SubmissionFormFinishCommand(:final result):
        if (result is SubmissionCaseArchived) {
          Toast(
            icon: AlgIcons.error,
            tone: ToastTone.error,
            text: context.locale.commonCaseArchivedElsewhere,
          ).show(context);
        }
        widget.router.finish(context, result);
      case SubmissionFormCloseCommand():
        widget.router.close(context);
      case SubmissionFormSaveFailedToast(:final canRetry):
        _showToast(context, _saveFailedToast(context, canRetry: canRetry));
      case SubmissionFormDeleteFailedToast():
        _showToast(
          context,
          Toast(
            icon: AlgIcons.cloudOff,
            text: context.locale.intakeSubmissionDeleteFailed,
            actionLabel: context.locale.commonRetry,
            onAction: () => add(const SubmissionFormDeleteConfirmedEvent()),
          ),
        );
    }
  }

  void _showToast(BuildContext context, Toast toast) => toast.show(
    context,
    position: ToastPosition.bottom,
    bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
  );

  Toast _saveFailedToast(BuildContext context, {required bool canRetry}) {
    final locale = context.locale;

    return canRetry
        ? Toast(
            icon: AlgIcons.cloudOff,
            text: locale.intakeSubmissionSaveFailed,
            actionLabel: locale.commonRetry,
            onAction: () => add(const SubmissionFormSaveTappedEvent()),
          )
        : Toast(icon: AlgIcons.error, text: locale.intakeSubmissionRejected);
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<SubmissionFormBloc, SubmissionFormCommand>(
      listener: (context, command) => unawaited(_onCommand(context, command)),
      child: BlocBuilder<SubmissionFormBloc, SubmissionFormState>(
        builder: (context, state) {
          final form = state.form;

          return PopScope(
            // Пока подача пишется, системная «назад» не закрывает форму.
            canPop: !state.isSaving,
            child: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SafeArea(
                    bottom: false,
                    child: _Header(
                      state: state,
                      onBack: () => add(const SubmissionFormBackTappedEvent()),
                    ),
                  ),
                  Expanded(
                    child: IntakeStepBody(
                      children: <Widget>[
                        SectionCaps(title: locale.intakeSubmissionDocumentCaps),
                        _DocumentCard(
                          form: state.form,
                          plan: state.plan,
                          onChange: () =>
                              unawaited(_changeDocument(state.form.templateId)),
                        ),
                        SectionCaps(
                          title: state.isFromPlan
                              ? locale.intakeSubmissionMarkChannelCaps
                              : locale.intakeSubmissionChannelCaps,
                        ),
                        _Channel(
                          state: state,
                          keys: _keys,
                          controllerOf: _controllerOf,
                          deliveredAtFocus: _deliveredAtFocus,
                          onEvent: add,
                        ),
                        if (form.asksResponse) ...<Widget>[
                          SectionCaps(
                            title: locale.intakeSubmissionResponseCaps,
                          ),
                          _Answers(
                            key: _keys.of(SubmissionField.response),
                            form: form,
                            error: state.errorOf(SubmissionField.response),
                            onSelected: (answer) =>
                                add(SubmissionFormAnswerSelectedEvent(answer)),
                          ),
                        ],
                        if (form.showsResponseAt)
                          _SubmissionDate(
                            field: SubmissionField.responseAt,
                            state: state,
                            keys: _keys,
                            controller: _controllerOf(
                              SubmissionField.responseAt,
                            ),
                            label: locale.intakeSubmissionResponseAtLabel,
                            action: TextInputAction.done,
                            onEvent: add,
                          ),
                        if (state.dueCaption case final caption?
                            when caption.isUnderResponse)
                          _DueCaption(caption),
                        // Реквизитов при «Ответа пока нет» нет — и пустого блока с отступом тоже.
                        if (form.asksResponse && form.showsResponseDetails)
                          _ResponseDetails(
                            state: state,
                            keys: _keys,
                            controllerOf: _controllerOf,
                            onEvent: add,
                            onPickEssence: () =>
                                unawaited(_pickEssence(form.responseEssence)),
                          ),
                      ],
                    ),
                  ),
                  StickyActionBar(
                    key: _actionsKey,
                    action: AppButton(
                      label: locale.intakeSubmissionSave,
                      onTap: () => add(const SubmissionFormSaveTappedEvent()),
                      variant: ButtonVariant.primaryGlow,
                      isLoading: state.isSaving,
                    ),
                    caption: state.isEditing
                        ? locale.intakeSubmissionDelete
                        : null,
                    captionLink: state.isEditing
                        ? locale.intakeSubmissionDelete
                        : null,
                    onCaptionTap: state.isEditing && !state.isSaving
                        ? () => add(const SubmissionFormDeleteTappedEvent())
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Шапка: из анкеты — «Подача · Что уже подавалось»; из «Мои подачи» —
/// «Подача · Мои подачи»; из плана — «Отметить подачу · Шаг N ·
/// {название}», без шага — «Документ плана», как у S9.
class _Header extends StatelessWidget {
  const _Header({required this.state, required this.onBack});

  final SubmissionFormState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final plan = state.plan;
    if (plan == null) {
      return ScreenHeader(
        title: locale.intakeSubmissionFormTitle,
        subtitle: state.isFromCase
            ? locale.intakeSubmissionFromSubmissions
            : locale.intakeSubmissionsTitle,
        onLeadingTap: onBack,
      );
    }

    final number = plan.stepNumber;
    final title = plan.stepTitle;

    return ScreenHeader(
      title: locale.intakeSubmissionMarkTitle,
      subtitle: number == null || title == null
          ? locale.intakeSubmissionMarkSubtitleNoStep
          : locale.intakeSubmissionMarkSubtitle(number, title),
      onLeadingTap: onBack,
    );
  }
}

/// КАК ПОДАВАЛИ: вкладки канала, даты и баннер про Госуслуги — в обоих
/// каналах. Почтой — две даты в строку.
class _Channel extends StatelessWidget {
  const _Channel({
    required this.state,
    required this.keys,
    required this.controllerOf,
    required this.deliveredAtFocus,
    required this.onEvent,
  });

  final SubmissionFormState state;
  final IntakeFieldKeys keys;
  final TextEditingController Function(SubmissionField) controllerOf;
  final FocusNode deliveredAtFocus;
  final ValueChanged<SubmissionFormEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = state.form;

    _SubmissionDate date(
      SubmissionField field,
      String label, {
      FocusNode? focusNode,
    }) => _SubmissionDate(
      field: field,
      state: state,
      keys: keys,
      controller: controllerOf(field),
      label: label,
      focusNode: focusNode,
      onEvent: onEvent,
    );
    final caption = state.dueCaption;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        IgnorePointer(
          ignoring: state.isSaving,
          child: SegmentedTabs(
            items: <String>[
              locale.intakeSubmissionChannelInPerson,
              locale.intakeSubmissionChannelPost,
            ],
            selectedIndex: SubmissionForm.channels.indexOf(form.channel),
            onChanged: (index) => onEvent(
              SubmissionFormChannelChangedEvent(SubmissionForm.channels[index]),
            ),
          ),
        ),
        if (form.isPost)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: date(
                  SubmissionField.submittedAt,
                  locale.intakeSubmissionSentAtLabel,
                ),
              ),
              const SizedBox(width: AlgLayout.twoUpGap),
              Expanded(
                child: date(
                  SubmissionField.deliveredAt,
                  locale.intakeSubmissionDeliveredAtLabel,
                  focusNode: deliveredAtFocus,
                ),
              ),
            ],
          )
        else
          date(
            SubmissionField.submittedAt,
            locale.intakeSubmissionSubmittedAtLabel,
          ),
        if (caption != null && !caption.isUnderResponse) _DueCaption(caption),
        if (form.showsTrackingNumber)
          _SubmissionText(
            field: SubmissionField.trackingNumber,
            state: state,
            keys: keys,
            controller: controllerOf(SubmissionField.trackingNumber),
            label: locale.intakeSubmissionTrackingNumberLabel,
            helperText: locale.intakeSubmissionTrackingNumberHint,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(
                SubmissionForm.trackingNumberLength,
              ),
            ],
            onEvent: onEvent,
          ),
        InfoBanner(
          icon: AlgIcons.info,
          text: locale.intakeSubmissionChannelBanner,
        ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}

/// Поле даты формы с ключом для прокрутки к ошибке.
class _SubmissionDate extends StatelessWidget {
  const _SubmissionDate({
    required this.field,
    required this.state,
    required this.keys,
    required this.controller,
    required this.label,
    required this.onEvent,
    this.action = TextInputAction.next,
    this.focusNode,
  });

  final SubmissionField field;
  final SubmissionFormState state;
  final IntakeFieldKeys keys;
  final TextEditingController controller;
  final String label;
  final ValueChanged<SubmissionFormEvent> onEvent;
  final TextInputAction action;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => DateField(
    key: keys.of(field),
    controller: controller,
    focusNode: focusNode,
    label: label,
    textInputAction: action,
    enabled: !state.isSaving,
    errorText: _errorText(context.locale),
    onChanged: (text) => onEvent(SubmissionFormTextChangedEvent(field, text)),
  );

  /// Отклонил сервер — его текст, если он есть.
  String? _errorText(AppLocalizations locale) {
    final error = state.errorOf(field);
    if (error == IntakeError.rejected) {
      return state.rejectedTexts[field] ?? error?.textOf(locale);
    }

    return error?.textOf(locale);
  }
}

/// Текстовое поле формы с ключом для прокрутки к ошибке: идентификатор,
/// номер документа.
class _SubmissionText extends StatelessWidget {
  const _SubmissionText({
    required this.field,
    required this.state,
    required this.keys,
    required this.controller,
    required this.label,
    required this.onEvent,
    this.hint,
    this.helperText,
    this.keyboardType,
    this.inputFormatters,
    this.action = TextInputAction.next,
  });

  final SubmissionField field;
  final SubmissionFormState state;
  final IntakeFieldKeys keys;
  final TextEditingController controller;
  final String label;
  final String? hint;

  /// Подсказка под полем — когда в [hint] она не помещается.
  final String? helperText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction action;
  final ValueChanged<SubmissionFormEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final error = state.errorOf(field);
    final errorText = _errorTextOf(state, field, context.locale);

    return AppTextField(
      key: keys.of(field),
      controller: controller,
      label: label,
      hint: hint,
      helperText: helperText,
      state: state.isSaving
          ? FieldState.disabled
          : error == null
          ? FieldState.normal
          : FieldState.error,
      errorText: errorText,
      keyboardType: keyboardType,
      textInputAction: action,
      inputFormatters: inputFormatters,
      onChanged: (text) => onEvent(SubmissionFormTextChangedEvent(field, text)),
    );
  }
}

/// Текст ошибки поля: отклонил сервер — его текст, если он есть.
String? _errorTextOf(
  SubmissionFormState state,
  SubmissionField field,
  AppLocalizations locale,
) {
  final error = state.errorOf(field);
  final text = error?.textOf(locale);

  return error == IntakeError.rejected
      ? state.rejectedTexts[field] ?? text
      : text;
}

/// Реквизиты ответа под «Дата ответа» (D65, ответ клиента 10): вид
/// документа чипами, номер, суть листом, при «Иное» — текст. Ничего
/// из этого не обязательно; повторное нажатие на чип снимает вид. Ошибки
/// у них бывают только от сервера (`422`) — встают под полем.
class _ResponseDetails extends StatelessWidget {
  const _ResponseDetails({
    required this.state,
    required this.keys,
    required this.controllerOf,
    required this.onEvent,
    required this.onPickEssence,
  });

  /// Высота пустого поля текста сути — короче, чем у ситуации.
  static const double _essenceTextMinHeight = 96;

  final SubmissionFormState state;
  final IntakeFieldKeys keys;
  final TextEditingController Function(SubmissionField) controllerOf;
  final ValueChanged<SubmissionFormEvent> onEvent;
  final VoidCallback onPickEssence;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = state.form;
    final essence = form.responseEssence;
    final essenceTextError = state.errorOf(SubmissionField.responseEssenceText);

    Widget? errorBelow(SubmissionField field) {
      final error = state.errorOf(field);
      if (error == null) return null;

      return IntakeBlockError(error, text: _errorTextOf(state, field, locale));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (form.showsDocKind)
          Column(
            key: keys.of(SubmissionField.responseDocKind),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FieldLabel(locale.intakeSubmissionDocKindLabel),
              IgnorePointer(
                ignoring: state.isSaving,
                child: IntakeChoiceChips<ResponseDocKind>(
                  options: <(ResponseDocKind, String)>[
                    for (final kind in SubmissionForm.docKinds)
                      (kind, SubmissionLabels.docKind(locale, kind)),
                  ],
                  selected: form.responseDocKind,
                  onSelected: (kind) =>
                      onEvent(SubmissionFormDocKindSelectedEvent(kind)),
                  onCleared: () =>
                      onEvent(const SubmissionFormDocKindSelectedEvent(null)),
                ),
              ),
              ?errorBelow(SubmissionField.responseDocKind),
            ],
          ),
        if (form.showsResponseNumber)
          _SubmissionText(
            field: SubmissionField.responseNumber,
            state: state,
            keys: keys,
            controller: controllerOf(SubmissionField.responseNumber),
            label: locale.intakeSubmissionNumberLabel,
            hint: locale.intakeSubmissionNumberHint,
            inputFormatters: const <TextInputFormatter>[
              CodePointLengthFormatter(SubmissionForm.responseNumberMaxLength),
            ],
            action: form.showsEssenceList || form.showsResponseEssenceText
                ? TextInputAction.next
                : TextInputAction.done,
            onEvent: onEvent,
          ),
        if (form.showsEssenceList)
          Column(
            key: keys.of(SubmissionField.responseEssence),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              IgnorePointer(
                ignoring: state.isSaving,
                child: PickerField(
                  label: locale.intakeSubmissionEssenceLabel,
                  icon: AlgIcons.description,
                  hint: locale.intakeSubmissionEssenceHint,
                  value: essence == null
                      ? null
                      : SubmissionLabels.essence(locale, essence),
                  onTap: onPickEssence,
                  onClear: essence == null
                      ? null
                      : () => onEvent(
                          const SubmissionFormEssenceSelectedEvent(null),
                        ),
                  clearLabel: essence == null
                      ? null
                      : locale.intakeSubmissionEssenceClear,
                ),
              ),
              ?errorBelow(SubmissionField.responseEssence),
            ],
          ),
        if (form.showsResponseEssenceText)
          Column(
            key: keys.of(SubmissionField.responseEssenceText),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Справка и уведомление — суть только текстом, подпись над ним
              // (D67); при «Иное» подпись у списка выше.
              if (!form.showsEssenceList)
                FieldLabel(locale.intakeSubmissionEssenceLabel),
              AppTextArea(
                controller: controllerOf(SubmissionField.responseEssenceText),
                maxLength: SubmissionForm.responseEssenceTextMaxLength,
                minHeight: _essenceTextMinHeight,
                hint: locale.intakeSubmissionEssenceTextHint,
                state: essenceTextError == null
                    ? FieldState.normal
                    : FieldState.error,
                readOnly: state.isSaving,
                onChanged: (text) => onEvent(
                  SubmissionFormTextChangedEvent(
                    SubmissionField.responseEssenceText,
                    text,
                  ),
                ),
              ),
              ?errorBelow(SubmissionField.responseEssenceText),
            ],
          ),
      ].divider(const SizedBox(height: AlgLayout.screenGap)),
    );
  }
}

/// Подпись срока под датой (SPEC AG-0023 §6.1).
class _DueCaption extends StatelessWidget {
  const _DueCaption(this.caption);

  final SubmissionDueCaption caption;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final date = AppDateFormat.dayMonth(
      caption.date,
      Localizations.localeOf(context),
    );
    final days = caption.days;

    return Text(
      switch (caption.kind) {
        SubmissionDueCaptionKind.response => locale.intakeSubmissionDueCaption(
          days,
          date,
        ),
        SubmissionDueCaptionKind.decision =>
          locale.intakeSubmissionDecisionDueCaption(days, date),
        SubmissionDueCaptionKind.appeal =>
          locale.intakeSubmissionAppealDueCaption(days, date),
        SubmissionDueCaptionKind.courtAppeal =>
          locale.intakeSubmissionCourtAppealDueCaption(days, date),
      },
      style: AlgTypography.caption.copyWith(color: context.alg.onSurfaceMuted),
    );
  }
}

/// ДОКУМЕНТ: название и «Изменить»; из плана — без «Изменить», с подписью
/// «Из плана · шаг N».
class _DocumentCard extends StatelessWidget {
  const _DocumentCard({
    required this.form,
    required this.plan,
    required this.onChange,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 4, 6, 4);

  final SubmissionForm form;
  final SubmissionPlanContext? plan;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final fromPlan = plan;
    final stepNumber = fromPlan?.stepNumber;

    return GlassPanel(
      padding: _padding,
      child: DocRow(
        icon: AlgIcons.description,
        iconColor: context.alg.onSurfaceMuted,
        title: SubmissionLabels.documentTitle(
          locale,
          templateId: form.templateId,
          item: form.item,
        ),
        caption: fromPlan == null
            ? null
            : stepNumber == null
            ? locale.intakeSubmissionFromPlan
            : locale.intakeSubmissionFromPlanStep(stepNumber),
        trailing: fromPlan == null
            ? TextLink(
                label: locale.intakeSubmissionChangeDocument,
                onTap: onChange,
              )
            : null,
      ),
    );
  }
}

/// ЧТО ПОЛУЧИЛИ В ОТВЕТ: один ответ радио-строками; у 5.35.1 КоАП
/// и 157 УК — два вида отказа и подпись, куда жаловаться (S4.5b-koap).
class _Answers extends StatelessWidget {
  const _Answers({
    required this.form,
    required this.error,
    required this.onSelected,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 6,
  );

  static const double _gap = 6;

  final SubmissionForm form;
  final IntakeError? error;
  final ValueChanged<SubmissionAnswer> onSelected;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final fieldError = error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassPanel(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final answer in form.answers)
                SheetOptionRow(
                  label: SubmissionLabels.answer(locale, answer),
                  selected: answer == form.answer,
                  onTap: () => onSelected(answer),
                ),
            ].divider(const SizedBox(height: _gap)),
          ),
        ),
        if (fieldError != null) IntakeBlockError(fieldError),
        if (form.isRefusalSplit) ...<Widget>[
          const SizedBox(height: _gap),
          Text(
            locale.intakeSubmissionRefusalCaption,
            style: AlgTypography.caption.copyWith(
              color: context.alg.onSurfaceMuted,
            ),
          ),
        ],
      ],
    );
  }
}
