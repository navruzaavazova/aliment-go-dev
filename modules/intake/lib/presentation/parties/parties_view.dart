import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/parties/bloc/parties_bloc.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.1 — стороны (SPEC §3).
///
/// Дата рождения должника с «Не знаю» и адрес регистрации стоят каждое своей
/// строкой, а не парой, как в макете: поле из пары «1fr 1fr» рядом со ссылкой
/// не вмещает дату уже на 402 (⏳ дизайнеру на сверку).
///
/// Контроллеры живут здесь: блок держит форму для правил, сам текст поля —
/// забота экрана. Стартовый текст — из формы блока (сессия или черновик).
class PartiesView extends StatefulWidget {
  const PartiesView({super.key});

  @override
  State<PartiesView> createState() => _PartiesViewState();
}

class _PartiesViewState extends State<PartiesView>
    with AddEventStateful<PartiesView, PartiesBloc, PartiesEvent> {
  final IntakeFieldKeys _keys = IntakeFieldKeys();
  final Map<PartiesField, TextEditingController> _controllers =
      <PartiesField, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerOf(PartiesField field) =>
      _controllers.putIfAbsent(
        field,
        () => TextEditingController(
          text: context.read<PartiesBloc>().state.form.textOf(field),
        ),
      );

  void _onChanged(PartiesField field, String text) =>
      add(PartiesTextChangedEvent(field, text));

  /// «Не знаю» стирает введённое и в поле, и в форме.
  void _setUnknown(PartiesField field, {required bool isUnknown}) {
    if (isUnknown) _controllerOf(field).clear();
    add(PartiesUnknownChangedEvent(field, isUnknown: isUnknown));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return UiCommandsConsumer<PartiesBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        step: IntakeStep.parties,
        keys: _keys,
      ),
      child: BlocBuilder<PartiesBloc, PartiesState>(
        builder: (context, state) {
          final form = state.form;

          return IntakeStepChromeReporter(
            step: IntakeStep.parties,
            isSaving: state.isSaving,
            onSubmit: () => add(const PartiesSubmittedEvent()),
            child: IntakeStepBody(
              children: <Widget>[
                SectionCaps(title: locale.intakePartiesCreditorCaps),
                IntakeTextField(
                  key: _keys.of(PartiesField.creditorFullName),
                  controller: _controllerOf(PartiesField.creditorFullName),
                  label: locale.intakeFullNameLabel,
                  keyboardType: TextInputType.name,
                  error: state.errorOf(PartiesField.creditorFullName),
                  onChanged: (text) =>
                      _onChanged(PartiesField.creditorFullName, text),
                ),
                IntakeTextField(
                  key: _keys.of(PartiesField.creditorAddress),
                  controller: _controllerOf(PartiesField.creditorAddress),
                  label: locale.intakePartiesCorrespondenceAddressLabel,
                  keyboardType: TextInputType.streetAddress,
                  error: state.errorOf(PartiesField.creditorAddress),
                  onChanged: (text) =>
                      _onChanged(PartiesField.creditorAddress, text),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: IntakeTextField(
                        key: _keys.of(PartiesField.creditorPhone),
                        controller: _controllerOf(PartiesField.creditorPhone),
                        label: locale.intakePartiesPhoneLabel,
                        keyboardType: TextInputType.phone,
                        onChanged: (text) =>
                            _onChanged(PartiesField.creditorPhone, text),
                      ),
                    ),
                    const SizedBox(width: AlgLayout.twoUpGap),
                    Expanded(
                      child: IntakeTextField(
                        key: _keys.of(PartiesField.creditorEmail),
                        controller: _controllerOf(PartiesField.creditorEmail),
                        label: locale.intakePartiesEmailLabel,
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (text) =>
                            _onChanged(PartiesField.creditorEmail, text),
                      ),
                    ),
                  ],
                ),
                SectionCaps(title: locale.intakePartiesDebtorCaps),
                IntakeTextField(
                  key: _keys.of(PartiesField.debtorFullName),
                  controller: _controllerOf(PartiesField.debtorFullName),
                  label: locale.intakeFullNameLabel,
                  keyboardType: TextInputType.name,
                  error: state.errorOf(PartiesField.debtorFullName),
                  onChanged: (text) =>
                      _onChanged(PartiesField.debtorFullName, text),
                ),
                UnknownAnswerField(
                  key: _keys.of(PartiesField.debtorBirthDate),
                  label: locale.intakeBirthDateLabel,
                  isUnknown: form.isDebtorBirthDateUnknown,
                  onUnknownTap: () => _setUnknown(
                    PartiesField.debtorBirthDate,
                    isUnknown: true,
                  ),
                  onEnterTap: () => _setUnknown(
                    PartiesField.debtorBirthDate,
                    isUnknown: false,
                  ),
                  field: DateField(
                    controller: _controllerOf(PartiesField.debtorBirthDate),
                    textInputAction: TextInputAction.next,
                    errorText: state
                        .errorOf(PartiesField.debtorBirthDate)
                        ?.textOf(locale),
                    onChanged: (text) =>
                        _onChanged(PartiesField.debtorBirthDate, text),
                  ),
                ),
                IntakeTextField(
                  key: _keys.of(PartiesField.debtorAddressRegistration),
                  controller: _controllerOf(
                    PartiesField.debtorAddressRegistration,
                  ),
                  label: locale.intakePartiesRegistrationAddressLabel,
                  hint: locale.intakePartiesRegistrationAddressHint,
                  keyboardType: TextInputType.streetAddress,
                  error: state.errorOf(PartiesField.debtorAddressRegistration),
                  onChanged: (text) =>
                      _onChanged(PartiesField.debtorAddressRegistration, text),
                ),
                UnknownAnswerField(
                  key: _keys.of(PartiesField.debtorAddressActual),
                  label: locale.intakePartiesActualAddressLabel,
                  isUnknown: form.isDebtorAddressActualUnknown,
                  onUnknownTap: () => _setUnknown(
                    PartiesField.debtorAddressActual,
                    isUnknown: true,
                  ),
                  onEnterTap: () => _setUnknown(
                    PartiesField.debtorAddressActual,
                    isUnknown: false,
                  ),
                  field: IntakeTextField(
                    controller: _controllerOf(PartiesField.debtorAddressActual),
                    hint: locale.intakePartiesActualAddressHint,
                    keyboardType: TextInputType.streetAddress,
                    textInputAction: TextInputAction.done,
                    onChanged: (text) =>
                        _onChanged(PartiesField.debtorAddressActual, text),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
