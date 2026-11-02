import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/plan_remote_data_source.dart';
import 'package:case_data/data/plan_urls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockRestClient extends Mock implements RestClientService {}

void main() {
  test('GET по адресу плана — план разобран моделью ядра', () async {
    final restClient = _MockRestClient();
    const planJson = <String, dynamic>{
      'id': 'plan-1',
      'case_id': 'case-1',
      'turn_id': 'turn-1',
      'version': 1,
      'stale': false,
      'created_at': '2026-10-01T10:00:00Z',
      'missing_fields': <String, dynamic>{},
      'algorithm': 'base',
      'summary': 'Пристав бездействует.',
      'assumptions': <String>[],
      'warnings': <Object>[],
      'steps': <Object>[],
      'documents': <Object>[],
    };
    when(() => restClient.get<Plan>(any(), parser: any(named: 'parser')))
        .thenAnswer((invocation) async {
          final parser = invocation.namedArguments[#parser] as DataParser<Plan>;

          return parser.parse(planJson);
        });

    final plan = await PlanRemoteDataSourceImpl(restClient: restClient)
        .getPlan(caseId: 'case-1');

    expect(plan.turnId, 'turn-1');
    verify(
      () => restClient.get<Plan>(
        PlanUrls.plan('case-1'),
        parser: any(named: 'parser'),
      ),
    ).called(1);
    expect(PlanUrls.plan('case-1'), '/api/v1/cases/case-1/plan');
  });

  test('версия плана — GET по адресу версии (D72)', () async {
    final restClient = _MockRestClient();
    when(() => restClient.get<Plan>(any(), parser: any(named: 'parser')))
        .thenAnswer((_) async => throw UnimplementedError());

    await expectLater(
      PlanRemoteDataSourceImpl(restClient: restClient)
          .getPlanVersion(caseId: 'case-1', version: 2),
      throwsUnimplementedError,
    );

    verify(
      () => restClient.get<Plan>(
        '/api/v1/cases/case-1/plans/2',
        parser: any(named: 'parser'),
      ),
    ).called(1);
    expect(PlanUrls.version('case-1', 2), '/api/v1/cases/case-1/plans/2');
  });
}
