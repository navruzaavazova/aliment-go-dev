import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/submission_form/bloc/submission_form_bloc.dart';
import 'package:intake/presentation/submission_form/submission_form.dart';
import 'package:intake/presentation/submission_form/submission_labels.dart';
import 'package:intake/router/submission_form_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// Форма подачи S4.5b (SPEC §3–§6): ДОКУМЕНТ · КАК ПОДАВАЛИ · ЧТО ПОЛУЧИЛИ
/// В ОТВЕТ и липкая «Сохранить подачу». При правке под кнопкой —
/// «Удалить подачу».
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
  final Map<SubmissionField, TextEditingController> _controllers =
      <SubmissionField, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerOf(SubmissionField field) =>
      _controllers.putIfAbsent(
        field,
        () => TextEditingController(
          text: context.read<SubmissionFormBloc>().state.form.textOf(field),
        ),
      );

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
        final form = context.read<SubmissionFormBloc>().state.form;
        final isConfirmed = await widget.router.confirmDelete(
          context,
          title: SubmissionLabels.documentTitle(
            context.locale,
            templateId: form.templateId,
            item: form.item,
          ),
        );
        if (isConfirmed && mounted) {
          add(const SubmissionFormDeleteConfirmedEvent());
        }
      case SubmissionFormFinishCommand(:final result):
        widget.router.finish(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<SubmissionFormBloc, SubmissionFormCommand>(
      listener: (context, command) => unawaited(_onCommand(context, command)),
      child: BlocBuilder<SubmissionFormBloc, SubmissionFormState>(
        builder: (context, state) => Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SafeArea(
                bottom: false,
                child: ScreenHeader(
                  title: locale.intakeSubmissionFormTitle,
                  subtitle: locale.intakeSubmissionsTitle,
                  onLeadingTap: () => widget.router.close(context),
                ),
              ),
              Expanded(
                child: IntakeStepBody(
                  children: <Widget>[
                    SectionCaps(title: locale.intakeSubmissionDocumentCaps),
                    _DocumentCard(
                      form: state.form,
                      onChange: () =>
                          unawaited(_changeDocument(state.form.templateId)),
                    ),
                    SectionCaps(title: locale.intakeSubmissionChannelCaps),
                    _Channel(
                      state: state,
                      keys: _keys,
                      controllerOf: _controllerOf,
                      onEvent: add,
                    ),
                    SectionCaps(title: locale.intakeSubmissionResponseCaps),
                    _Answers(
                      key: _keys.of(SubmissionField.response),
                      form: state.form,
                      error: state.errorOf(SubmissionField.response),
                      onSelected: (answer) =>
                          add(SubmissionFormAnswerSelectedEvent(answer)),
                    ),
                    if (state.form.showsResponseAt)
                      _SubmissionDate(
                        field: SubmissionField.responseAt,
                        state: state,
                        keys: _keys,
                        controller: _controllerOf(SubmissionField.responseAt),
                        label: locale.intakeSubmissionResponseAtLabel,
                        action: TextInputAction.done,
                        onEvent: add,
                      ),
                  ],
                ),
              ),
              StickyActionBar(
                action: AppButton(
                  label: locale.intakeSubmissionSave,
                  onTap: () => add(const SubmissionFormSaveTappedEvent()),
                  variant: ButtonVariant.primaryGlow,
                ),
                caption: state.isEditing ? locale.intakeSubmissionDelete : null,
                captionLink: state.isEditing
                    ? locale.intakeSubmissionDelete
                    : null,
                onCaptionTap: state.isEditing
                    ? () => add(const SubmissionFormDeleteTappedEvent())
                    : null,
              ),
            ],
          ),
        ),
      ),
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
    required this.onEvent,
  });

  final SubmissionFormState state;
  final IntakeFieldKeys keys;
  final TextEditingController Function(SubmissionField) controllerOf;
  final ValueChanged<SubmissionFormEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final form = state.form;

    _SubmissionDate date(SubmissionField field, String label) =>
        _SubmissionDate(
          field: field,
          state: state,
          keys: keys,
          controller: controllerOf(field),
          label: label,
          onEvent: onEvent,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedTabs(
          items: <String>[
            locale.intakeSubmissionChannelInPerson,
            locale.intakeSubmissionChannelPost,
          ],
          selectedIndex: SubmissionForm.channels.indexOf(form.channel),
          onChanged: (index) => onEvent(
            SubmissionFormChannelChangedEvent(SubmissionForm.channels[index]),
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
                ),
              ),
            ],
          )
        else
          date(
            SubmissionField.submittedAt,
            locale.intakeSubmissionSubmittedAtLabel,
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
  });

  final SubmissionField field;
  final SubmissionFormState state;
  final IntakeFieldKeys keys;
  final TextEditingController controller;
  final String label;
  final ValueChanged<SubmissionFormEvent> onEvent;
  final TextInputAction action;

  @override
  Widget build(BuildContext context) => DateField(
    key: keys.of(field),
    controller: controller,
    label: label,
    textInputAction: action,
    errorText: state.errorOf(field)?.textOf(context.locale),
    onChanged: (text) => onEvent(SubmissionFormDateChangedEvent(field, text)),
  );
}

/// ДОКУМЕНТ: название и «Изменить».
class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.form, required this.onChange});

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 4, 6, 4);

  final SubmissionForm form;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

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
        trailing: TextLink(
          label: locale.intakeSubmissionChangeDocument,
          onTap: onChange,
        ),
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
