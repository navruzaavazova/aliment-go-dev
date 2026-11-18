import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:reference/data/data_source/question_bank_remote_data_source.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/reference_urls.dart';
import 'package:reference/domain/entities/question.dart';

import '../../support/question_bank_fixture.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  late _MockRestClient restClient;
  late QuestionBankRemoteDataSourceImpl dataSource;

  setUp(() {
    restClient = _MockRestClient();
    dataSource = QuestionBankRemoteDataSourceImpl(restClient: restClient);
  });

  When<Future<QuestionBankResponse>> whenGet() => when(
    () => restClient.get<QuestionBankResponse>(
      any(),
      parser: any(named: 'parser'),
    ),
  );

  test(
    'GET /question-bank — банк разобран, ask_when сохранён для кэша',
    () async {
      whenGet().thenAnswer((invocation) async {
        final parser =
            invocation.namedArguments[#parser]
                as DataParser<QuestionBankResponse>;

        return parser.parse(questionBankJson);
      });

      final bank = await dataSource.get();

      expect(bank.version, 'v1');
      expect(bank.questions.map((q) => q.id), ['q5_1', 'q7_2', 'q9_1']);
      expect(bank.questions.first.options.last.value, 'unknown');
      expect(bank.questions.last.type, QuestionType.number);
      expect(bank.questions.first.askWhen, 'always');
      verify(
        () => restClient.get<QuestionBankResponse>(
          ReferenceUrls.questionBank,
          parser: any(named: 'parser'),
        ),
      ).called(1);
      expect(ReferenceUrls.questionBank, '/api/v1/question-bank');
    },
  );

  test('группа 2: поля, раскрытие, исключающий вариант (D66)', () async {
    whenGet().thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser]
              as DataParser<QuestionBankResponse>;

      return parser.parse(questionBankGroup2Json);
    });

    final questions = (await dataSource.get()).questions;
    final employer = questions.first;
    final sickLeave = questions[1];
    final exceptions = questions[2];

    expect(employer.type, QuestionType.fields);
    expect(employer.fields.map((f) => (f.key, f.required)), [
      ('name', true),
      ('address', false),
    ]);
    expect(employer.followUp, isNull);
    expect(sickLeave.followUp?.onValue, 'yes');
    expect(sickLeave.followUp?.type, QuestionFollowUpKind.yearPeriod);
    expect(sickLeave.fields, isEmpty);
    expect(exceptions.options.map((o) => o.exclusive), [false, true]);
  });

  test('незнакомый вид раскрытия — unknown, разбор не падает', () async {
    whenGet().thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser]
              as DataParser<QuestionBankResponse>;

      return parser.parse({
        'version': 'v2',
        'questions': [
          {
            'id': 'q5_9',
            'block': 'debtor',
            'text': 'Больничный?',
            'type': 'single',
            'options': [
              {'value': 'yes', 'label': 'Да'},
            ],
            'follow_up': {'on_value': 'yes', 'type': 'date_range'},
            'field': 'debtor_profile.sick_leave',
            'ask_when': 'always',
          },
        ],
      });
    });

    expect(
      (await dataSource.get()).questions.single.followUp?.type,
      QuestionFollowUpKind.unknown,
    );
  });

  test('незнакомый тип — unknown, разбор не падает', () async {
    whenGet().thenAnswer((invocation) async {
      final parser =
          invocation.namedArguments[#parser]
              as DataParser<QuestionBankResponse>;

      return parser.parse({
        'version': 'v2',
        'questions': [
          {
            'id': 'q10_1',
            'block': 'other',
            'text': 'Новый вопрос',
            'type': 'slider',
            'options': <Object>[],
            'field': 'other.value',
            'ask_when': 'always',
          },
        ],
      });
    });

    expect(
      (await dataSource.get()).questions.single.type,
      QuestionType.unknown,
    );
  });

  test('ошибка сети пробрасывается как есть', () {
    whenGet().thenThrow(const NoConnectionFailure());

    expect(dataSource.get, throwsA(isA<NoConnectionFailure>()));
  });
}
