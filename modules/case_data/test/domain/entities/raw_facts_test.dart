import 'package:case_data/domain/entities/raw_facts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const facts = RawFacts({
    'debtor_profile': {'wanted': 'no', 'employment': null},
    'liability': {
      'administrative': {'status': 'yes', 'works_served': 'partial'},
    },
    'submissions': <Object>[],
  });

  Object? valueAt(String path) => switch (facts.at(path)) {
    FactPresent(:final value) => value,
    FactAbsent() => #absent,
  };

  test('значение по точечному пути', () {
    expect(valueAt('debtor_profile.wanted'), 'no');
    expect(valueAt('liability.administrative.works_served'), 'partial');
    expect(valueAt('liability.administrative'), {
      'status': 'yes',
      'works_served': 'partial',
    });
  });

  test('null — ключ есть («не знаю», D44)', () {
    expect(valueAt('debtor_profile.employment'), isNull);
  });

  test('нет ключа или путь через не-объект — FactAbsent', () {
    expect(valueAt('debtor_profile.hiding_signs'), #absent);
    expect(valueAt('blocks.search.reason'), #absent);
    expect(valueAt('debtor_profile.wanted.status'), #absent);
    expect(valueAt('submissions.0'), #absent);
    expect(RawFacts.empty.at('debtor_profile'), isA<FactAbsent>());
  });
}
