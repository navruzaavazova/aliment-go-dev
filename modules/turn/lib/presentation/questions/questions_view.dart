import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question.dart';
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
  void _onCommand(BuildContext context, QuestionsCommand command) {
    final router = widget.router;

    switch (command) {
      case QuestionsOpenTurnCommand(:final turnId):
        router.openTurn(context, turnId: turnId);
      case QuestionsOpenCaseCommand():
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
  const _QuestionsContent({required this.state, required this.onEvent});

  final QuestionsState state;
  final ValueChanged<QuestionsEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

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
                    number: index + 1,
                    question: question,
                    choice: state.choices[question.id],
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

/// Вопрос банка → карточка кита.
///
/// Вариант `unknown` из банка в списке не рисуется: его роль играет ссылка
/// «Не знаю», а при отправке «Не знаю» и так уходит как `unknown`.
class _QuestionItem extends StatelessWidget {
  const _QuestionItem({
    required this.number,
    required this.question,
    required this.choice,
    required this.onEvent,
  });

  static const String _unknownValue = 'unknown';

  final int number;
  final Question question;
  final AnswerChoice? choice;

  /// `null` — ответы уходят, выбор не меняется.
  final ValueChanged<QuestionsEvent>? onEvent;

  @override
  Widget build(BuildContext context) {
    final choice = this.choice;
    final isUnknown = choice?.isUnknown ?? false;
    final options = question.options
        .where((option) => option.value != _unknownValue)
        .toList(growable: false);
    final id = question.id;

    return QuestionCard(
      number: number,
      question: question.text,
      kind: switch (question.type) {
        QuestionType.single => QuestionCardKind.single,
        QuestionType.multi => QuestionCardKind.multi,
        _ => QuestionCardKind.unsupported,
      },
      options: <QuestionCardOption>[
        for (final option in options)
          QuestionCardOption(
            label: option.label,
            isSelected: choice?.values.contains(option.value) ?? false,
          ),
      ],
      isUnknown: isUnknown,
      onOptionTap: (index) {
        final value = options[index].value;
        _send(
          question.type == QuestionType.multi
              ? QuestionMultiToggled(questionId: id, value: value)
              : QuestionSingleSelected(questionId: id, value: value),
        );
      },
      onUnknownTap: () => _send(QuestionUnknownTapped(id)),
      onChooseTap: () => _send(QuestionChooseTapped(id)),
    );
  }

  void _send(QuestionsEvent event) => onEvent?.call(event);
}
