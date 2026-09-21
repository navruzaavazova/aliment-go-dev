import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

void main() {
  Child childBornOn(DateTime birthDate) =>
      Child(fullName: 'Иванов Пётр', birthDate: birthDate);

  group('ChildAge', () {
    test('полных лет считается от даты рождения', () {
      final child = childBornOn(DateTime.parse('2018-05-01'));

      expect(child.ageOn(DateTime.parse('2026-09-20')), 8);
      expect(child.isMinorOn(DateTime.parse('2026-09-20')), isTrue);
    });

    test('в день рождения возраст уже новый', () {
      final child = childBornOn(DateTime.parse('2018-05-01'));

      expect(child.ageOn(DateTime.parse('2026-04-30')), 7);
      expect(child.ageOn(DateTime.parse('2026-05-01')), 8);
    });

    test(
      'граница 18 лет: накануне — несовершеннолетний, в день рождения — нет',
      () {
        final child = childBornOn(DateTime.parse('2008-06-15'));

        expect(child.ageOn(DateTime.parse('2026-06-14')), 17);
        expect(child.isMinorOn(DateTime.parse('2026-06-14')), isTrue);
        expect(child.ageOn(DateTime.parse('2026-06-15')), 18);
        expect(child.isMinorOn(DateTime.parse('2026-06-15')), isFalse);
      },
    );

    test('рождённый 29 февраля взрослеет 1 марта в невисокосный год', () {
      final child = childBornOn(DateTime.parse('2008-02-29'));

      expect(child.ageOn(DateTime.parse('2026-02-28')), 17);
      expect(child.isMinorOn(DateTime.parse('2026-02-28')), isTrue);
      expect(child.ageOn(DateTime.parse('2026-03-01')), 18);
      expect(child.isMinorOn(DateTime.parse('2026-03-01')), isFalse);
      // В високосный год — ровно в свой день.
      expect(child.ageOn(DateTime.parse('2028-02-29')), 20);
    });

    test('день рождения сегодня, но год ещё не наступил', () {
      final child = childBornOn(DateTime.parse('2020-12-31'));

      expect(child.ageOn(DateTime.parse('2020-12-31')), 0);
      expect(child.ageOn(DateTime.parse('2021-01-01')), 0);
      expect(child.ageOn(DateTime.parse('2021-12-31')), 1);
    });
  });
}
