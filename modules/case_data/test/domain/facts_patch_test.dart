import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FactsPatch.fromPaths (D61)', () {
    test('точечные пути — вложенный merge-patch', () {
      expect(
        FactsPatch.fromPaths(const {
          'debtor_profile.employer_name': 'ООО «Ромашка»',
          'debtor_profile.known_property': 'Авто',
          'enforcement.osp.name': 'Тверской ОСП',
          'note': null,
        }).value,
        {
          'debtor_profile': {
            'employer_name': 'ООО «Ромашка»',
            'known_property': 'Авто',
          },
          'enforcement': {
            'osp': {'name': 'Тверской ОСП'},
          },
          'note': null,
        },
      );
    });

    test('пусто — пустой патч', () {
      expect(FactsPatch.fromPaths(const {}).isEmpty, isTrue);
    });

    test('путь внутри другого пути перекрывает скаляр объектом', () {
      expect(FactsPatch.fromPaths(const {'a': 1, 'a.b': 2}).value, {
        'a': {'b': 2},
      });
      expect(FactsPatch.fromPaths(const {'a.b': 2, 'a': 1}).value, {
        'a': {'b': 2},
      });
    });
  });
}
