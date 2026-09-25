import 'package:turn/data/dto/question_bank_response.dart';
import 'package:turn/data/mapper/question_bank_mapper.dart';
import 'package:turn/domain/entities/question.dart';
import 'package:turn/domain/entities/question_bank.dart';

import 'question_bank_fixture.dart';

/// Банк из фикстуры в доменном виде.
final QuestionBank fixtureBank = QuestionBankResponse.fromJson(questionBankJson)
    .toEntity();

/// Раунд из трёх вопросов: `single` с `unknown` в банке, `multi` без него
/// и `number`, для которого поля нет.
final List<Question> fixtureRound = <Question>[
  fixtureBank['q5_1']!,
  fixtureBank['q7_2']!,
  fixtureBank['q9_1']!,
];
