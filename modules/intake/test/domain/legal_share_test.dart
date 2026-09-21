import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/legal_share.dart';

void main() {
  ChildDraft child(String birthDate) =>
      ChildDraft(fullName: 'Ребёнок', birthDate: DateTime.parse(birthDate));

  group('legalShareFor', () {
    test('один — 1/4, двое — 1/3, трое и больше — 1/2', () {
      expect(legalShareFor(1), '1/4');
      expect(legalShareFor(2), '1/3');
      expect(legalShareFor(3), '1/2');
      expect(legalShareFor(7), '1/2');
    });

    test('детей нет — доли нет', () {
      expect(legalShareFor(0), isNull);
      expect(legalShareFor(-1), isNull);
    });
  });

  group('legalShareForChildren', () {
    final today = DateTime.parse('2026-09-20');

    test('совершеннолетние в долю не считаются', () {
      final children = [child('2018-05-01'), child('2006-01-01')];

      expect(minorChildrenCount(children, on: today), 1);
      expect(legalShareForChildren(children, on: today), '1/4');
    });

    test('недозаполненная карточка не считается: возраст неизвестен', () {
      final children = [child('2018-05-01'), const ChildDraft(fullName: 'Б')];

      expect(minorChildrenCount(children, on: today), 1);
    });

    test('все дети выросли — доли по закону нет', () {
      final children = [child('2000-01-01'), child('2005-06-15')];

      expect(legalShareForChildren(children, on: today), isNull);
    });
  });
}
