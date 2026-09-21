import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/children/bloc/children_bloc.dart';
import 'package:intake/presentation/children/children_field.dart';
import 'package:intake/presentation/children/children_form.dart';
import 'package:intake/presentation/children/widgets/child_card.dart';
import 'package:intake/presentation/shared/intake_block_error.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:intake/presentation/shared/intake_step_scaffold.dart';
import 'package:intake/presentation/shared/intake_text_field.dart';
import 'package:intake/router/intake_step_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.2 — дети (SPEC §3): вступление, карточка на ребёнка, доля по закону
/// один раз под списком — только при несовершеннолетних, — «Добавить ребёнка».
///
/// Карточки и их поля привязаны к локальному id ребёнка, а не к индексу:
/// удаление первой карточки не перепутает поля и контроллеры остальных.
class ChildrenView extends StatefulWidget {
  const ChildrenView({required this.router, super.key});

  final IntakeStepRouter router;

  @override
  State<ChildrenView> createState() => _ChildrenViewState();
}

class _ChildrenViewState extends State<ChildrenView>
    with AddEventStateful<ChildrenView, ChildrenBloc, ChildrenEvent> {
  final IntakeFieldKeys _keys = IntakeFieldKeys();
  final Map<ChildrenField, TextEditingController> _controllers =
      <ChildrenField, TextEditingController>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerOf(ChildrenField field) =>
      _controllers.putIfAbsent(
        field,
        () => TextEditingController(
          text: context.read<ChildrenBloc>().state.form.textOf(field),
        ),
      );

  /// Контроллеры удалённой карточки освобождаются после кадра: до
  /// перерисовки её поля ещё смонтированы и держат их.
  void _remove(int childId) {
    final released = <TextEditingController?>[
      _controllers.remove(ChildNameField(childId)),
      _controllers.remove(ChildBirthDateField(childId)),
    ].nonNulls.toList();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in released) {
        controller.dispose();
      }
    });

    add(ChildrenRemovedEvent(childId));
  }

  static String? _ageText(AppLocalizations locale, ChildAgeInfo? age) =>
      switch (age) {
        null => null,
        (years: 0, isMinor: _) => locale.intakeChildAgeInfant,
        (:final years, isMinor: true) => locale.intakeChildAgeMinor(years),
        (:final years, isMinor: false) => locale.intakeChildAgeAdult(years),
      };

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final router = widget.router;

    return UiCommandsConsumer<ChildrenBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        router: router,
        keys: _keys,
      ),
      child: BlocBuilder<ChildrenBloc, ChildrenState>(
        builder: (context, state) {
          final form = state.form;
          final share = form.legalShare;
          final listError = state.errorOf(const ChildrenListField());
          final secondaryStyle = AlgTypography.secondary.copyWith(
            color: context.alg.onSurfaceVariant,
          );

          return IntakeStepScaffold(
            step: IntakeStep.children,
            title: locale.intakeChildrenTitle,
            onBack: () => router.goBack(context),
            actionLabel: locale.intakeNext,
            onAction: () => add(const ChildrenSubmittedEvent()),
            isSaving: state.isSaving,
            children: <Widget>[
              Text(locale.intakeChildrenIntro, style: secondaryStyle),
              ...form.children.indexed.map((entry) {
                final (index, child) = entry;
                final nameField = ChildNameField(child.id);
                final birthDateField = ChildBirthDateField(child.id);

                return ChildCard(
                  key: ValueKey<int>(child.id),
                  number: index + 1,
                  onRemove: () => _remove(child.id),
                  age: _ageText(locale, form.ageOf(child)),
                  nameField: IntakeTextField(
                    key: _keys.of(nameField),
                    controller: _controllerOf(nameField),
                    label: locale.intakeFullNameLabel,
                    keyboardType: TextInputType.name,
                    error: state.errorOf(nameField),
                    onChanged: (text) =>
                        add(ChildrenNameChangedEvent(child.id, text)),
                  ),
                  birthDateField: DateField(
                    key: _keys.of(birthDateField),
                    controller: _controllerOf(birthDateField),
                    label: locale.intakeBirthDateLabel,
                    textInputAction: TextInputAction.next,
                    errorText: state.errorOf(birthDateField)?.textOf(locale),
                    onChanged: (text) =>
                        add(ChildrenBirthDateChangedEvent(child.id, text)),
                  ),
                );
              }),
              if (share != null)
                Text(
                  locale.intakeChildrenLegalShare(share),
                  style: secondaryStyle,
                ),
              Column(
                key: _keys.of(const ChildrenListField()),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppButton(
                    label: locale.intakeChildrenAdd,
                    onTap: () => add(const ChildrenAddedEvent()),
                    variant: ButtonVariant.secondary,
                    size: ButtonSize.md50,
                    leading: AlgIcons.add,
                  ),
                  if (listError != null) IntakeBlockError(listError),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
