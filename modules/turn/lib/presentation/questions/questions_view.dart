import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/services/answer_choice_validator.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';
import 'package:turn/router/questions_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// S7 (SPEC AG-0011 §6): шапка «Уточнение N из 3» с прогрессом раундов,
/// баннер, карточка на вопрос и липкая «Продолжить».
///
/// Вопросы не показать — экран ошибки, как S6-err: «Повторить» и «Вернуться
/// к делу». Системная «назад» — к делу, как «Назад» в шапке.
class QuestionsView extends StatefulWidget {
  const QuestionsView({required this.router, super.key});

  /// Раундов уточнений не больше трёх — прогресс в шапке считается от них.
  static const int maxRounds = 3;

  final QuestionsRouter router;

  @override
  State<QuestionsView> createState() => _QuestionsViewState();
}

class _QuestionsViewState extends State<QuestionsView>
    with AddEventStateful<QuestionsView, QuestionsBloc, QuestionsEvent> {
  static const Duration _scrollDuration = Duration(milliseconds: 300);

  /// Карточки по `question_id` — прокрутка к первой с ошибкой (D66).
  final Map<String, GlobalKey> _cardKeys = {};

  GlobalKey _cardKey(String questionId) =>
      _cardKeys.putIfAbsent(questionId, GlobalKey.new);

  void _onCommand(BuildContext context, QuestionsCommand command) {
    final router = widget.router;

    switch (command) {
      case QuestionsScrollToCommand(:final questionId):
        final card = _cardKeys[questionId]?.currentContext;
        if (card != null) {
          unawaited(
            Scrollable.ensureVisible(
              card,
              duration: _scrollDuration,
              curve: Curves.easeOut,
            ),
          );
        }
      case QuestionsOpenTurnCommand(:final turnId):
        router.openTurn(context, turnId: turnId);
      case QuestionsOpenCaseCommand():
        router.openCase(context);
      case QuestionsCaseArchivedCommand():
        Toast(
          icon: AlgIcons.error,
          tone: ToastTone.error,
          text: context.locale.commonCaseArchivedElsewhere,
        ).show(context);
        router.openCase(context);
      case QuestionsNoConnectionCommand():
        Toast(
          icon: AlgIcons.cloudOff,
          text: context.locale.commonNoConnection,
        ).show(context);
      case QuestionsSomethingWentWrongCommand():
        Toast(
          icon: AlgIcons.error,
          text: context.locale.commonSomethingWentWrong,
        ).show(context);
    }
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<QuestionsBloc, QuestionsCommand>(
        listener: _onCommand,
        child: BlocBuilder<QuestionsBloc, QuestionsState>(
          builder: (context, state) => PopScope(
            // «Назад» — к делу, а не на S6: ход с вопросами закончился.
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) add(const QuestionsBackTapped());
            },
            child: Scaffold(
              body: switch (state.phase) {
                QuestionsPhase.loading => const _QuestionsLoading(),
                QuestionsPhase.error => _QuestionsError(onEvent: add),
                QuestionsPhase.questions => _QuestionsContent(
                  state: state,
                  onEvent: add,
                  cardKey: _cardKey,
                ),
              },
            ),
          ),
        ),
      );
}

/// Ход и банк грузятся: из кэша это мгновенно, по сети — секунда.
class _QuestionsLoading extends StatelessWidget {
  const _QuestionsLoading();

  @override
  Widget build(BuildContext context) =>
      Center(child: Spinner(color: context.alg.primary));
}

/// Вопросы не показать: нет сети, банк не загрузился, ни одного вопроса
/// раунда нет в банке. Тексты — черновики (⏳ Q36).
class _QuestionsError extends StatelessWidget {
  const _QuestionsError({required this.onEvent});

  final ValueChanged<QuestionsEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            illustration: EmptyKind.offline,
            title: locale.questionsErrorTitle,
            text: locale.questionsErrorText,
            actionLabel: locale.commonRetry,
            onAction: () => onEvent(const QuestionsRequested()),
            secondaryLabel: locale.turnBackToCase,
            onSecondary: () => onEvent(const QuestionsBackTapped()),
          ),
        ),
      ),
    );
  }
}

class _QuestionsContent extends StatelessWidget {
  const _QuestionsContent({
    required this.state,
    required this.onEvent,
    required this.cardKey,
  });

  final QuestionsState state;
  final ValueChanged<QuestionsEvent> onEvent;
  final GlobalKey Function(String questionId) cardKey;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final errors = state.visibleErrors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SafeArea(
          bottom: false,
          child: ScreenHeader(
            title: locale.questionsTitle(state.round),
            subtitle: locale.questionsSubtitle,
            progress: state.round / QuestionsView.maxRounds,
            onLeadingTap: () => onEvent(const QuestionsBackTapped()),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: AlgLayout.scrollPadding.copyWith(
              bottom: AlgLayout.screenGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                InfoBanner(icon: AlgIcons.info, text: locale.questionsBanner),
                for (final (index, question) in state.questions.indexed)
                  _QuestionItem(
                    key: cardKey(question.id),
                    number: index + 1,
                    question: question,
                    choice: state.choices[question.id],
                    error: errors[question.id],
                    currentYear: state.currentYear,
                    onEvent: state.isSubmitting ? null : onEvent,
                  ),
              ].divider(const SizedBox(height: AlgLayout.screenGap)),
            ),
          ),
        ),
        StickyActionBar(
          action: AppButton(
            label: locale.questionsContinue,
            onTap: () => onEvent(const QuestionsSubmitTapped()),
            variant: ButtonVariant.primaryGlow,
            isEnabled: state.canSubmit,
            isLoading: state.isSubmitting,
          ),
        ),
      ],
    );
  }
}

/// Вопрос банка → карточка кита (D66):
/// - `single` и `multi` — варианты; вариант `unknown` из банка в списке не
///   рисуется: его роль играет ссылка «Не знаю», при отправке «Не знаю»
///   и так уходит как `unknown`;
/// - раскрытие — `unknown` вариантом, ссылки нет, период под `on_value`
///   (макет AG-0027);
/// - поля и «Ничего из этого» — «Не знаю» переключателем;
/// - остальное — карточка без ввода с единственным «Не знаю».
class _QuestionItem extends StatelessWidget {
  const _QuestionItem({
    required this.number,
    required this.question,
    required this.choice,
    required this.error,
    required this.currentYear,
    required this.onEvent,
    super.key,
  });

  static const String _unknownValue = 'unknown';

  /// Пределы полей работодателя в кодовых точках (D66).
  static const Map<String, int> _maxLength = {'name': 200, 'address': 300};

  final int number;
  final Question question;
  final AnswerChoice? choice;
  final QuestionAnswerError? error;
  final int currentYear;

  /// `null` — ответы уходят, выбор не меняется.
  final ValueChanged<QuestionsEvent>? onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final choice = this.choice;
    final isUnknown = choice?.isUnknown ?? false;
    final selected = choice?.values ?? const <String>{};
    final period = choice?.period;
    final from = period?.from ?? '';
    final to = period?.to ?? '';
    final toToday = period?.toToday ?? false;
    final followUp = question.supportedFollowUp;
    final kind = switch (question.type) {
      _ when !question.isAnswerable => QuestionCardKind.unsupported,
      QuestionType.single => QuestionCardKind.single,
      QuestionType.multi => QuestionCardKind.multi,
      QuestionType.fields => QuestionCardKind.fields,
      _ => QuestionCardKind.unsupported,
    };
    final isToggle =
        kind == QuestionCardKind.fields ||
        AnswerChoiceValidator.hasExclusive(question);
    final options = followUp != null
        ? question.options
        : question.options
              .where((option) => option.value != _unknownValue)
              .toList(growable: false);
    final followUpIndex = followUp == null
        ? null
        : options.indexWhere((option) => option.value == followUp.onValue);
    final isOpen =
        followUp != null && !isUnknown && selected.contains(followUp.onValue);
    final emptyRequired = error == QuestionAnswerError.requiredFieldEmpty
        ? AnswerChoiceValidator.emptyRequiredFields(question, choice)
        : const <String>{};
    final id = question.id;

    return QuestionCard(
      number: number,
      question: question.text,
      kind: kind,
      unknown: followUp != null
          ? QuestionCardUnknown.none
          : isToggle
          ? QuestionCardUnknown.toggle
          : QuestionCardUnknown.link,
      options: <QuestionCardOption>[
        for (final option in options)
          QuestionCardOption(
            label: option.label,
            isSelected: selected.contains(option.value),
            isExclusive: option.exclusive,
          ),
      ],
      fields: <QuestionCardField>[
        if (kind == QuestionCardKind.fields)
          for (final field in question.fields)
            QuestionCardField(
              label: field.required
                  ? field.label
                  : locale.questionsFieldOptional(field.label),
              value: choice?.fieldValues[field.key] ?? '',
              maxLength: _maxLength[field.key],
              errorText: emptyRequired.contains(field.key)
                  ? locale.questionsAnswerFieldRequired
                  : null,
            ),
      ],
      isUnknown: isUnknown,
      isError: error != null,
      errorText: switch (error) {
        QuestionAnswerError.notAnswered => locale.questionsAnswerRequired,
        QuestionAnswerError.nothingSelected =>
          locale.questionsAnswerNothingSelected,
        // У периода и полей строка — под ними, а не под вариантами.
        QuestionAnswerError.periodInvalid ||
        QuestionAnswerError.requiredFieldEmpty ||
        null => null,
      },
      followUpIndex: followUpIndex,
      followUp: isOpen
          ? QuestionYearPeriodField(
              from: from,
              to: to,
              isToToday: toToday,
              errorText: error == QuestionAnswerError.periodInvalid
                  ? locale.questionsAnswerPeriodInvalid('$currentYear')
                  : null,
              onFromChanged: onEvent == null
                  ? null
                  : (from) => _send(
                      QuestionPeriodChanged(
                        questionId: id,
                        from: from,
                        to: to,
                        toToday: toToday,
                      ),
                    ),
              onToChanged: onEvent == null
                  ? null
                  : (to) => _send(
                      QuestionPeriodChanged(
                        questionId: id,
                        from: from,
                        to: to,
                        toToday: toToday,
                      ),
                    ),
              onToTodayChanged: onEvent == null
                  ? null
                  : (toToday) => _send(
                      QuestionPeriodChanged(
                        questionId: id,
                        from: from,
                        to: to,
                        toToday: toToday,
                      ),
                    ),
            )
          : null,
      onOptionTap: (index) {
        final value = options[index].value;
        _send(
          question.type == QuestionType.multi
              ? QuestionMultiToggled(questionId: id, value: value)
              : QuestionSingleSelected(questionId: id, value: value),
        );
      },
      // Пока ответы уходят, поля не правятся: иначе набранное откатилось бы
      // к выбору блока.
      onFieldChanged: onEvent == null
          ? null
          : (index, text) => _send(
              QuestionFieldChanged(
                questionId: id,
                key: question.fields[index].key,
                text: text,
              ),
            ),
      onUnknownTap: () => _send(QuestionUnknownTapped(id)),
      onChooseTap: () => _send(QuestionChooseTapped(id)),
    );
  }

  void _send(QuestionsEvent event) => onEvent?.call(event);
}
