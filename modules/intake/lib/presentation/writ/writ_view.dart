import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:intake/presentation/writ/bloc/writ_bloc.dart';
import 'package:intake/presentation/writ/writ_form.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.3 — исполнительный документ (SPEC §3): вид документа, реквизиты,
/// вид назначения и его размер. Состав полей под «АЛИМЕНТЫ НАЗНАЧЕНЫ»
/// следует выбранному виду.
class WritView extends StatefulWidget {
  const WritView({super.key});

  @override
  State<WritView> createState() => _WritViewState();
}

class _WritViewState extends State<WritView>
    with AddEventStateful<WritView, WritBloc, WritEvent> {
  final IntakeFieldKeys _keys = IntakeFieldKeys();
  final Map<WritField, TextEditingController> _controllers =
      <WritField, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerOf(WritField field) =>
      _controllers.putIfAbsent(
        field,
        () => TextEditingController(
          text: context.read<WritBloc>().state.form.textOf(field),
        ),
      );

  void _onChanged(WritField field, String text) =>
      add(WritTextChangedEvent(field, text));

  /// Смена вида стирает ввод скрытых полей и в форме, и в самих полях:
  /// иначе поле, появившись снова, показало бы стёртое.
  void _selectKind(AlimonyKind kind) {
    final next = context.read<WritBloc>().state.form.withKind(kind);
    if (!next.showsAmount) _controllers[WritField.fixedAmount]?.clear();
    if (!next.showsFixedSince) _controllers[WritField.fixedSince]?.clear();

    add(WritKindChangedEvent(kind));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final kinds = <(AlimonyKind, String)>[
      (AlimonyKind.share, locale.intakeWritKindShare),
      (AlimonyKind.fixed, locale.intakeWritKindFixed),
      (AlimonyKind.mixed, locale.intakeWritKindMixed),
    ];

    return UiCommandsConsumer<WritBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        step: IntakeStep.writ,
        keys: _keys,
      ),
      child: BlocBuilder<WritBloc, WritState>(
        builder: (context, state) {
          final form = state.form;
          final kindError = state.errorOf(WritField.alimonyKind);
          final shareError = state.errorOf(WritField.share);

          return IntakeStepChromeReporter(
            step: IntakeStep.writ,
            isSaving: state.isSaving,
            onSubmit: () => add(const WritSubmittedEvent()),
            child: IntakeStepBody(
              children: <Widget>[
                SectionCaps(title: locale.intakeWritTypeCaps),
                SegmentedTabs(
                  items: <String>[
                    locale.intakeWritTypeList,
                    locale.intakeWritTypeOrder,
                  ],
                  selectedIndex: WritForm.types.indexOf(form.type),
                  onChanged: (index) =>
                      add(WritTypeChangedEvent(WritForm.types[index])),
                ),
                IntakeTextField(
                  key: _keys.of(WritField.issuedBy),
                  controller: _controllerOf(WritField.issuedBy),
                  label: locale.intakeWritIssuedByLabel,
                  error: state.errorOf(WritField.issuedBy),
                  onChanged: (text) => _onChanged(WritField.issuedBy, text),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: DateField(
                        key: _keys.of(WritField.issuedAt),
                        controller: _controllerOf(WritField.issuedAt),
                        label: locale.intakeWritDateLabel,
                        textInputAction: TextInputAction.next,
                        errorText: state
                            .errorOf(WritField.issuedAt)
                            ?.textOf(locale),
                        onChanged: (text) =>
                            _onChanged(WritField.issuedAt, text),
                      ),
                    ),
                    const SizedBox(width: AlgLayout.twoUpGap),
                    Expanded(
                      child: IntakeTextField(
                        key: _keys.of(WritField.number),
                        controller: _controllerOf(WritField.number),
                        label: locale.intakeWritNumberLabel,
                        onChanged: (text) => _onChanged(WritField.number, text),
                      ),
                    ),
                  ],
                ),
                SectionCaps(title: locale.intakeWritKindCaps),
                Column(
                  key: _keys.of(WritField.alimonyKind),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ...<Widget>[
                      for (final (kind, label) in kinds)
                        SheetOptionRow(
                          label: label,
                          selected: form.alimonyKind == kind,
                          onTap: () => _selectKind(kind),
                        ),
                    ].divider(const SizedBox(height: AlgLayout.screenGap)),
                    if (kindError != null) IntakeBlockError(kindError),
                  ],
                ),
                if (form.showsShare)
                  Column(
                    key: _keys.of(WritField.share),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      IntakeChoiceChips<String>(
                        options: <(String, String)>[
                          for (final share in WritForm.shares) (share, share),
                        ],
                        selected: form.share,
                        onSelected: (share) =>
                            add(WritShareChangedEvent(share)),
                      ),
                      if (shareError != null) IntakeBlockError(shareError),
                    ],
                  ),
                if (form.showsAmount)
                  AmountField(
                    key: _keys.of(WritField.fixedAmount),
                    controller: _controllerOf(WritField.fixedAmount),
                    label: locale.intakeWritFixedAmountLabel,
                    textInputAction: form.showsFixedSince
                        ? TextInputAction.next
                        : TextInputAction.done,
                    errorText: state
                        .errorOf(WritField.fixedAmount)
                        ?.textOf(locale),
                    onChanged: (text) =>
                        _onChanged(WritField.fixedAmount, text),
                  ),
                if (form.showsFixedSince)
                  DateField(
                    key: _keys.of(WritField.fixedSince),
                    controller: _controllerOf(WritField.fixedSince),
                    label: locale.intakeWritFixedSinceLabel,
                    textInputAction: TextInputAction.done,
                    errorText: state
                        .errorOf(WritField.fixedSince)
                        ?.textOf(locale),
                    onChanged: (text) => _onChanged(WritField.fixedSince, text),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
