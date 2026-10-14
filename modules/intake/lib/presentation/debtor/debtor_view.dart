import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/presentation/debtor/bloc/debtor_bloc.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/shared/intake_choice_chips.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:intake/presentation/shared/intake_field_keys.dart';
import 'package:intake/presentation/shared/intake_question.dart';
import 'package:intake/presentation/shared/intake_step_body.dart';
import 'package:intake/presentation/shared/intake_step_chrome_reporter.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_command_handler.dart';
import 'package:ui_kit/ui_kit.dart';

/// S4.6 — «О должнике» (D64): вопросы группы 1 клиента одной прокручиваемой
/// страницей, по макету AG-0025: вопрос — белая карточка с подписью
/// и чипами, зависимые вопросы — `FollowUpBlock` с серой обводкой внутри
/// карточки вопроса,
/// который их открыл, множественный выбор — `ChecklistRow`. S4.4 карточек
/// не знает — там вопросы стоят на фоне экрана (⏳ дизайнеру на сверку).
///
/// Обязательных полей нет. Повторное нажатие на выбранный чип снимает ответ:
/// «ответа нет» (модель уточнит на S7) и «Не знаю» (не уточнит) — разные
/// исходы. Заголовки групп, вводная строка и подписи ссылок — черновики
/// (⏳ Q55).
class DebtorView extends StatefulWidget {
  const DebtorView({required this.links, super.key});

  /// Внешние переходы — реестр розыска ФССП.
  final IntakeLinks links;

  @override
  State<DebtorView> createState() => _DebtorViewState();
}

class _DebtorViewState extends State<DebtorView>
    with AddEventStateful<DebtorView, DebtorBloc, DebtorEvent> {
  final IntakeFieldKeys _keys = IntakeFieldKeys();
  late final TextEditingController _dateController;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(
      text: context.read<DebtorBloc>().state.form.administrativeDate,
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  /// Ответ, закрывающий ветку 5.35.1 КоАП, стирает дату и в форме, и в самом
  /// поле: иначе поле, появившись снова, показало бы стёртое.
  void _selectAdministrative(YesNoUnknown? answer) {
    if (answer != YesNoUnknown.yes) _dateController.clear();
    add(DebtorAdministrativeChangedEvent(answer));
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final options = _DebtorOptions(locale);
    // Обводка зависимых блоков: подложка у них белая, как и у карточки.
    final followUpBorder = context.alg.hairline;

    return UiCommandsConsumer<DebtorBloc, IntakeStepCommand>(
      listener: (context, command) => handleIntakeStepCommand(
        context,
        command,
        step: IntakeStep.debtor,
        keys: _keys,
      ),
      child: BlocBuilder<DebtorBloc, DebtorState>(
        builder: (context, state) {
          final answers = state.form.answers;

          return IntakeStepChromeReporter(
            step: IntakeStep.debtor,
            isSaving: state.isSaving,
            onSubmit: () => add(const DebtorSubmittedEvent()),
            child: IntakeStepBody(
              children: <Widget>[
                Text(
                  locale.intakeDebtorIntro,
                  style: AlgTypography.secondary.copyWith(
                    color: context.alg.onSurfaceVariant,
                  ),
                ),
                SectionCaps(title: locale.intakeDebtorWantedCaps),
                _QuestionCard(
                  children: <Widget>[
                    _ChoiceQuestion<YesNoUnknown>(
                      title: locale.intakeDebtorWantedQuestion,
                      options: options.yesNoUnknown,
                      selected: answers.wanted,
                      onChanged: (answer) =>
                          add(DebtorWantedChangedEvent(answer)),
                      footer: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextLink(
                          label: locale.intakeDebtorWantedLink,
                          icon: AlgIcons.openInNew,
                          textAlign: TextAlign.start,
                          onTap: () =>
                              unawaited(widget.links.openWantedRegistry()),
                        ),
                      ),
                    ),
                    if (answers.showsHidingSigns)
                      _ChoiceQuestion<HidingSigns>(
                        title: locale.intakeDebtorHidingQuestion,
                        options: options.hidingSigns,
                        selected: answers.hidingSigns,
                        isFollowUp: true,
                        onChanged: (answer) =>
                            add(DebtorHidingSignsChangedEvent(answer)),
                      ),
                  ],
                ),
                SectionCaps(title: locale.intakeDebtorWorkCaps),
                _QuestionCard(
                  children: <Widget>[
                    _ChoiceQuestion<Employment>(
                      title: locale.intakeDebtorEmploymentQuestion,
                      options: options.employment,
                      selected: answers.employment,
                      onChanged: (answer) =>
                          add(DebtorEmploymentChangedEvent(answer)),
                    ),
                  ],
                ),
                _QuestionCard(
                  children: <Widget>[
                    _ChoiceQuestion<HasProperty>(
                      title: locale.intakeDebtorPropertyQuestion,
                      options: options.hasProperty,
                      selected: answers.hasProperty,
                      onChanged: (answer) =>
                          add(DebtorPropertyChangedEvent(answer)),
                    ),
                  ],
                ),
                SectionCaps(title: locale.intakeDebtorFamilyCaps),
                _QuestionCard(
                  children: <Widget>[
                    _ChoiceQuestion<YesNoUnknown>(
                      title: locale.intakeDebtorMarriageQuestion,
                      options: options.yesNoUnknown,
                      selected: answers.newMarriage,
                      onChanged: (answer) =>
                          add(DebtorMarriageChangedEvent(answer)),
                    ),
                    if (answers.showsSpouseProperty)
                      _ChoiceQuestion<YesNoUnknown>(
                        title: locale.intakeDebtorSpousePropertyQuestion,
                        options: options.yesNoUnknown,
                        selected: answers.spouseProperty,
                        isFollowUp: true,
                        onChanged: (answer) =>
                            add(DebtorSpousePropertyChangedEvent(answer)),
                      ),
                    if (answers.showsSpouseKinds)
                      FollowUpBlock(
                        title: locale.intakeDebtorSpouseKindsQuestion,
                        borderColor: followUpBorder,
                        child: _Checklist<SpousePropertyKind>(
                          options: options.spouseKinds,
                          selected: answers.spousePropertyKinds ?? const [],
                          onToggled: (kind) =>
                              add(DebtorSpouseKindToggledEvent(kind)),
                        ),
                      ),
                  ],
                ),
                _QuestionCard(
                  children: <Widget>[
                    _ChoiceQuestion<YesNoUnknown>(
                      title: locale.intakeDebtorDrivesQuestion,
                      options: options.yesNoUnknown,
                      selected: answers.drivesCar,
                      onChanged: (answer) =>
                          add(DebtorDrivesCarChangedEvent(answer)),
                    ),
                  ],
                ),
                SectionCaps(title: locale.intakeDebtorLiabilityCaps),
                _QuestionCard(
                  children: <Widget>[
                    _ChoiceQuestion<YesNoUnknown>(
                      title: locale.intakeDebtorAdministrativeQuestion,
                      options: options.yesNoUnknown,
                      selected: answers.administrativeStatus,
                      onChanged: _selectAdministrative,
                    ),
                    if (answers.showsAdministrativeDetails) ...<Widget>[
                      FollowUpBlock(
                        key: _keys.of(DebtorField.administrativeDate),
                        title: locale.intakeDebtorAdministrativeDateQuestion,
                        borderColor: followUpBorder,
                        child: DateField(
                          controller: _dateController,
                          textInputAction: TextInputAction.done,
                          errorText: state
                              .errorOf(DebtorField.administrativeDate)
                              ?.textOf(locale),
                          onChanged: (text) =>
                              add(DebtorAdministrativeDateChangedEvent(text)),
                        ),
                      ),
                      _ChoiceQuestion<WorksServed>(
                        title: locale.intakeDebtorWorksQuestion,
                        options: options.worksServed,
                        selected: answers.worksServed,
                        isFollowUp: true,
                        onChanged: (answer) =>
                            add(DebtorWorksServedChangedEvent(answer)),
                      ),
                      _ChoiceQuestion<YesNoUnknown>(
                        title: locale.intakeDebtorCriminalQuestion,
                        options: options.yesNoUnknown,
                        selected: answers.criminalStatus,
                        isFollowUp: true,
                        onChanged: (answer) =>
                            add(DebtorCriminalChangedEvent(answer)),
                      ),
                    ],
                  ],
                ),
                SectionCaps(title: locale.intakeDebtorDocumentsCaps),
                _QuestionCard(
                  children: <Widget>[
                    IntakeQuestion(
                      title: locale.intakeDebtorDocumentsQuestion,
                      child: _Checklist<DocumentOnHand>(
                        options: options.documents,
                        selected: answers.documentsOnHand ?? const [],
                        onToggled: (document) =>
                            add(DebtorDocumentToggledEvent(document)),
                        exclusive: ChecklistRow(
                          title: locale.intakeDebtorDocumentsNone,
                          checked: answers.hasNoDocuments,
                          onChanged: (isNone) => add(
                            DebtorNoDocumentsChangedEvent(isNone: isNone),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Карточка вопроса: вопрос и зависимые от него — на одной белой подложке
/// без размытия, зависимые встают под ответом, который их открыл (макет
/// AG-0025). Подложка зависимых блока тоже белая — их отделяет обводка
/// `hairline` (`FollowUpBlock.borderColor`).
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.children});

  static const EdgeInsets _padding = EdgeInsets.all(16);

  /// Промежуток между вопросом и зависимыми блоками.
  static const double _gap = 12;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.alg.containerLow,
      borderRadius: BorderRadius.circular(AlgShapes.radiusCard),
      border: Border.all(color: context.alg.outlineVariant),
    ),
    child: Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children.divider(const SizedBox(height: _gap)),
      ),
    ),
  );
}

/// Варианты ответов шага в порядке показа — порядке клиента.
class _DebtorOptions {
  const _DebtorOptions(this._locale);

  final AppLocalizations _locale;

  List<(YesNoUnknown, String)> get yesNoUnknown => <(YesNoUnknown, String)>[
    (YesNoUnknown.yes, _locale.intakeAnswerYes),
    (YesNoUnknown.no, _locale.intakeAnswerNo),
    (YesNoUnknown.unknown, _locale.intakeAnswerUnknown),
  ];

  List<(HidingSigns, String)> get hidingSigns => <(HidingSigns, String)>[
    (HidingSigns.bailiffSaysMissing, _locale.intakeDebtorHidingBailiff),
    (HidingSigns.selfHiding, _locale.intakeDebtorHidingSelf),
    (HidingSigns.no, _locale.intakeAnswerNo),
    (HidingSigns.unknown, _locale.intakeAnswerUnknown),
  ];

  /// `Employment.disabled` шаг не предлагает — в списке клиента его нет.
  List<(Employment, String)> get employment => <(Employment, String)>[
    (Employment.official, _locale.intakeDebtorEmploymentOfficial),
    (Employment.unofficial, _locale.intakeDebtorEmploymentUnofficial),
    (Employment.pension, _locale.intakeDebtorEmploymentPension),
    (
      Employment.officialAndPension,
      _locale.intakeDebtorEmploymentOfficialAndPension,
    ),
    (Employment.unemployed, _locale.intakeDebtorEmploymentUnemployed),
    (Employment.hiddenIncome, _locale.intakeDebtorEmploymentHiddenIncome),
    (Employment.unknown, _locale.intakeAnswerUnknown),
  ];

  List<(HasProperty, String)> get hasProperty => <(HasProperty, String)>[
    (HasProperty.movable, _locale.intakeDebtorPropertyMovable),
    (HasProperty.real, _locale.intakeDebtorPropertyReal),
    (HasProperty.both, _locale.intakeDebtorPropertyBoth),
    (HasProperty.no, _locale.intakeAnswerNo),
    (HasProperty.unknown, _locale.intakeAnswerUnknown),
  ];

  List<(SpousePropertyKind, String)> get spouseKinds =>
      <(SpousePropertyKind, String)>[
        (SpousePropertyKind.car, _locale.intakeDebtorSpouseKindCar),
        (SpousePropertyKind.apartment, _locale.intakeDebtorSpouseKindApartment),
        (SpousePropertyKind.house, _locale.intakeDebtorSpouseKindHouse),
        (SpousePropertyKind.land, _locale.intakeDebtorSpouseKindLand),
        (SpousePropertyKind.dacha, _locale.intakeDebtorSpouseKindDacha),
      ];

  List<(WorksServed, String)> get worksServed => <(WorksServed, String)>[
    (WorksServed.yes, _locale.intakeAnswerYes),
    (WorksServed.no, _locale.intakeAnswerNo),
    (WorksServed.partial, _locale.intakeDebtorWorksPartial),
    (WorksServed.notAssigned, _locale.intakeDebtorWorksNotAssigned),
    (WorksServed.unknown, _locale.intakeAnswerUnknown),
  ];

  List<(DocumentOnHand, String)> get documents => <(DocumentOnHand, String)>[
    (DocumentOnHand.openingOrder, _locale.intakeDebtorDocumentOpeningOrder),
    (DocumentOnHand.debtCalc, _locale.intakeDebtorDocumentDebtCalc),
    (DocumentOnHand.refusals, _locale.intakeDebtorDocumentRefusals),
    (
      DocumentOnHand.complaintsAndReplies,
      _locale.intakeDebtorDocumentComplaints,
    ),
    (DocumentOnHand.other, _locale.intakeDebtorDocumentOther),
  ];
}

/// Вопрос с одиночным выбором чипами: обычный или зависимый
/// ([isFollowUp] — подложкой под ответом, который его открыл). Повторное
/// нажатие на выбранный чип снимает ответ — [onChanged] получает `null`.
class _ChoiceQuestion<T extends Object> extends StatelessWidget {
  const _ChoiceQuestion({
    required this.title,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.isFollowUp = false,
    this.footer,
  });

  final String title;
  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool isFollowUp;

  /// Под чипами — ссылка на реестр.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final link = footer;
    final chips = IntakeChoiceChips<T>(
      options: options,
      selected: selected,
      onSelected: onChanged,
      onCleared: () => onChanged(null),
    );
    final answer = link == null
        ? chips
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[chips, link],
          );

    return isFollowUp
        ? FollowUpBlock(
            title: title,
            borderColor: context.alg.hairline,
            child: answer,
          )
        : IntakeQuestion(title: title, child: answer);
  }
}

/// Множественный выбор строками-чекбоксами под пояснением «Можно выбрать
/// несколько». [exclusive] — последняя строка, исключающая остальные
/// («Ничего нет»).
class _Checklist<T extends Object> extends StatelessWidget {
  const _Checklist({
    required this.options,
    required this.selected,
    required this.onToggled,
    this.exclusive,
  });

  /// Промежуток между строками — как между чипами формы.
  static const double _gap = 8;

  final List<(T, String)> options;
  final List<T> selected;
  final ValueChanged<T> onToggled;
  final Widget? exclusive;

  @override
  Widget build(BuildContext context) {
    final last = exclusive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          context.locale.intakeDebtorMultiHint,
          style: AlgTypography.caption.copyWith(
            color: context.alg.onSurfaceMuted,
          ),
        ),
        for (final (value, label) in options) ...<Widget>[
          const SizedBox(height: _gap),
          ChecklistRow(
            title: label,
            checked: selected.contains(value),
            onChanged: (_) => onToggled(value),
          ),
        ],
        if (last != null) ...<Widget>[const SizedBox(height: _gap), last],
      ],
    );
  }
}
