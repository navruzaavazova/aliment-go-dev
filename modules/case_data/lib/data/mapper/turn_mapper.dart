import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/mapper/answer_value_mapper.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_result.dart';
import 'package:core_contracts/core_contracts.dart';

/// `TurnResponse` → [Turn].
extension TurnMapper on TurnResponse {
  /// [logger] — предупреждение, когда итог хода пришёл не по схеме: экран
  /// уведёт к делу, а в ленте будет видно почему. В плане и стопе нет данных
  /// дела (D6), в лог они не попадают.
  Turn toEntity({Logger? logger}) => Turn(
    id: id,
    caseId: caseId,
    status: status,
    input: _input(),
    createdAt: createdAt,
    completedAt: completedAt,
    stage: stage,
    failureCode: failure?.code,
    result: _result(logger),
  );

  /// `TurnRequest` — `oneOf`: ход с ситуацией (`message`), ход с ответами
  /// на вопросы (`answers`) или ход блока (`block_id` + `answers`, D74).
  /// Незнакомый вариант и ответы формы, которой клиент не отправляет (число,
  /// `Period`), — [UnsupportedTurnInput]: повторить такой ход один в один
  /// клиент не может. `message: null` — текст стёрт после итога разбора или
  /// по TTL (D72): [ErasedMessageTurnInput].
  TurnInput _input() {
    final message = input['message'];
    if (message is String) return MessageTurnInput(message);
    if (input.containsKey('message') && message == null) {
      return const ErasedMessageTurnInput();
    }

    final answers = input['answers'];
    final blockId = input['block_id'];
    if (blockId is String && answers is List) {
      final parsed = _answers(answers);

      return parsed == null
          ? const UnsupportedTurnInput()
          : BlockTurnInput(blockId: blockId, answers: parsed);
    }
    if (answers is! List || answers.isEmpty) {
      return const UnsupportedTurnInput();
    }

    final parsed = _answers(answers);

    return parsed == null
        ? const UnsupportedTurnInput()
        : AnswersTurnInput(parsed);
  }

  /// Ответы хода; хоть один не по схеме или формы, которой клиент
  /// не отправляет, — `null`.
  static List<QuestionAnswer>? _answers(List<Object?> answers) {
    final parsed = <QuestionAnswer>[];
    for (final answer in answers) {
      // `value` обязателен: `null` — это «Не знаю», а не отсутствие ключа.
      if (answer is! Map || !answer.containsKey('value')) return null;
      final questionId = answer['question_id'];
      final value = answerValueFromJson(answer['value']);
      if (questionId is! String || value == null) return null;
      parsed.add(QuestionAnswer(questionId: questionId, value: value));
    }

    return List.unmodifiable(parsed);
  }

  /// `TurnResult` — `oneOf` с дискриминатором `status`: `need_info`, `ready`
  /// и `stop`. Незнакомый вариант и вариант не по схеме —
  /// [UnsupportedTurnResult]: экран ведёт к делу, а не падает.
  TurnResult? _result(Logger? logger) {
    final result = this.result;
    if (result == null) return null;

    final parsed = switch (result['status']) {
      _needInfo => _needInfoResult(result),
      _ready => _readyResult(result, id, logger),
      _stop => _stopResult(result),
      _ => const UnsupportedTurnResult(),
    };
    if (parsed is UnsupportedTurnResult) {
      logger?.warning(
        'Итог хода $id (${result['status']}) не разобран — экран ведёт к делу',
      );
    }

    return parsed;
  }

  static TurnResult _needInfoResult(Map<String, dynamic> result) {
    final round = result['round'];
    final questions = result['questions'];
    final reason = result['reason'];
    final blockId = result['block_id'];

    if (round is! int ||
        questions is! List ||
        reason is! String ||
        blockId is! String?) {
      return const UnsupportedTurnResult();
    }

    final questionIds = questions.whereType<String>().toList(growable: false);
    if (questionIds.length != questions.length) {
      return const UnsupportedTurnResult();
    }

    return NeedInfoTurnResult(
      round: round,
      questionIds: questionIds,
      reason: reason,
      blockId: blockId,
    );
  }

  /// План разбирает модель ядра; не по схеме — [UnsupportedTurnResult].
  /// Неизвестные значения enum плана — `unknown`, это не поломка (D15).
  static TurnResult _readyResult(
    Map<String, dynamic> result,
    String turnId,
    Logger? logger,
  ) {
    final plan = result['plan'];
    if (plan is! Map<String, dynamic>) return const UnsupportedTurnResult();

    try {
      return ReadyTurnResult(Plan.fromJson(plan));
    } on Object catch (error, stackTrace) {
      // Битый план от бэкенда: json_serializable бросает TypeError
      // или CheckedFromJsonException — для экрана это одно и то же.
      logger?.warning(
        'План хода $turnId не по схеме',
        error: error,
        stackTrace: stackTrace,
      );

      return const UnsupportedTurnResult();
    }
  }

  static TurnResult _stopResult(Map<String, dynamic> result) {
    final reasonCode = result['reason_code'];
    if (reasonCode is! String) return const UnsupportedTurnResult();

    return StopTurnResult(StopReason.fromWire(reasonCode));
  }

  static const _needInfo = 'need_info';
  static const _ready = 'ready';
  static const _stop = 'stop';
}
