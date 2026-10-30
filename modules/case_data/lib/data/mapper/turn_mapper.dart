import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/turn_response.dart';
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

  /// `TurnRequest` — `oneOf`: ход с ситуацией (`message`) либо ход с ответами
  /// на вопросы (`answers`). Незнакомый вариант и ответы формы, которой клиент
  /// не отправляет (число, `Period`), — [UnsupportedTurnInput]: повторить такой
  /// ход один в один клиент не может. `message: null` — текст стёрт после
  /// итога разбора или по TTL (D72): [ErasedMessageTurnInput].
  TurnInput _input() {
    final message = input['message'];
    if (message is String) return MessageTurnInput(message);
    if (input.containsKey('message') && message == null) {
      return const ErasedMessageTurnInput();
    }

    final answers = input['answers'];
    if (answers is! List || answers.isEmpty) {
      return const UnsupportedTurnInput();
    }

    final parsed = <QuestionAnswer>[];
    for (final answer in answers) {
      // `value` обязателен: `null` — это «Не знаю», а не отсутствие ключа.
      if (answer is! Map || !answer.containsKey('value')) {
        return const UnsupportedTurnInput();
      }
      final questionId = answer['question_id'];
      final value = _answerValue(answer['value']);
      if (questionId is! String || value == null) {
        return const UnsupportedTurnInput();
      }
      parsed.add(QuestionAnswer(questionId: questionId, value: value));
    }

    return AnswersTurnInput(List.unmodifiable(parsed));
  }

  /// `AnswerValue` → домен; форма, которой клиент не отправляет, — `null`.
  static AnswerValue? _answerValue(Object? value) => switch (value) {
    null => const NullAnswerValue(),
    final String value => StringAnswerValue(value),
    final List<Object?> values when values.every((v) => v is String) =>
      StringListAnswerValue(List.unmodifiable(values.cast<String>())),
    final Map<String, Object?> map => _objectAnswerValue(map),
    _ => null,
  };

  /// Ключи, которых нет у ответа `fields`: они у `FollowUpAnswer` и `Period`
  /// (контракт, `AnswerValue.oneOf`, D66).
  static const _reservedKeys = {'status', 'period', 'from', 'to'};

  /// Объект ответа (D66): `FollowUpAnswer` — ровно ключи `status` и `period`;
  /// `fields` — строки и `null`, без ключей [_reservedKeys]. `Period` клиент
  /// не отправляет — не поднимается.
  static AnswerValue? _objectAnswerValue(Map<String, Object?> map) {
    if (map.length == 2 &&
        map.containsKey('status') &&
        map.containsKey('period')) {
      final status = map['status'];
      final period = map['period'];
      if (status is! String) return null;
      if (period == null) return FollowUpAnswerValue(status: status);
      // `to_year` `null` — «по сегодня» (D67).
      if (period is! Map<String, Object?> ||
          period['from_year'] is! int ||
          period['to_year'] is! int?) {
        return null;
      }

      return FollowUpAnswerValue(
        status: status,
        period: YearPeriod.fromJson(period),
      );
    }

    if (map.isEmpty ||
        map.keys.any(_reservedKeys.contains) ||
        !map.values.every((v) => v == null || v is String)) {
      return null;
    }

    return FieldsAnswerValue(Map.unmodifiable(map.cast<String, String?>()));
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

    if (round is! int || questions is! List || reason is! String) {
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
