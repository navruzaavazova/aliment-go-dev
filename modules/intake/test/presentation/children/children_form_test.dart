import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/presentation/children/children_field.dart';
import 'package:intake/presentation/children/children_form.dart';
import 'package:intake/presentation/shared/intake_error.dart';

void main() {
  final today = DateTime(2026, 9, 20);

  ChildrenForm empty() => ChildrenForm.fromDraft(const [], filledOn: today);

  group('карточки', () {
    test('первый вход — одна пустая карточка', () {
      final form = empty();

      expect(form.children, const <ChildEntry>[ChildEntry(id: 0)]);
    });

    test('из черновика — порядок ввода, даты строкой', () {
      final drafts = <ChildDraft>[
        ChildDraft(fullName: 'Артём', birthDate: DateTime(2018, 3, 2)),
        const ChildDraft(fullName: 'Вера'),
      ];
      final form = ChildrenForm.fromDraft(drafts, filledOn: today);

      expect(form.children, const <ChildEntry>[
        ChildEntry(id: 0, fullName: 'Артём', birthDate: '02.03.2018'),
        ChildEntry(id: 1, fullName: 'Вера'),
      ]);
    });

    test('добавить — в конец, id не повторяются даже после удаления', () {
      final form = empty().added().removed(1).added();

      expect(form.children.map((child) => child.id), <int>[0, 2]);
    });

    test('удалить первую — поля остальных остаются при своих id', () {
      final form = empty()
          .withFullName(0, 'Артём')
          .added()
          .withFullName(1, 'Вера')
          .removed(0);

      expect(form.children, const <ChildEntry>[
        ChildEntry(id: 1, fullName: 'Вера'),
      ]);
      expect(form.textOf(const ChildNameField(1)), 'Вера');
      expect(form.textOf(const ChildNameField(0)), isEmpty);
    });

    test('удалили последнюю — карточек ноль', () {
      expect(empty().removed(0).children, isEmpty);
    });
  });

  group('проверка по «Дальше»', () {
    test('детей нет — ошибка списка', () {
      expect(
        empty().removed(0).validate(today: today),
        <ChildrenField, IntakeError>{
          const ChildrenListField(): IntakeError.noChildren,
        },
      );
    });

    test('пустая карточка — ФИО и дата с текстами S4.2', () {
      expect(empty().validate(today: today), <ChildrenField, IntakeError>{
        const ChildNameField(0): IntakeError.fullNameMissing,
        const ChildBirthDateField(0): IntakeError.childBirthDateMissing,
      });
    });

    test('ФИО из пробелов, несуществующая и будущая дата', () {
      final form = empty()
          .withFullName(0, '   ')
          .withBirthDate(0, '31.02.2024')
          .added()
          .withFullName(1, 'Вера')
          .withBirthDate(1, '01.01.2027');

      expect(form.validate(today: today), <ChildrenField, IntakeError>{
        const ChildNameField(0): IntakeError.fullNameMissing,
        const ChildBirthDateField(0): IntakeError.dateInvalid,
        const ChildBirthDateField(1): IntakeError.childBirthDateInFuture,
      });
    });

    test('ошибки в порядке карточек', () {
      final form = empty().added();

      expect(form.validate(today: today).keys, const <ChildrenField>[
        ChildNameField(0),
        ChildBirthDateField(0),
        ChildNameField(1),
        ChildBirthDateField(1),
      ]);
    });
  });

  group('возраст и доля', () {
    test('возраст на дату заполнения; младше года — 0 лет', () {
      final form = empty()
          .withBirthDate(0, '02.03.2018')
          .added()
          .withBirthDate(1, '01.05.2026');

      expect(form.ageOf(form.children.first), (years: 8, isMinor: true));
      expect(form.ageOf(form.children.last), (years: 0, isMinor: true));
    });

    test('18 лет в день рождения — совершеннолетний; накануне — нет', () {
      final adult = empty().withBirthDate(0, '20.09.2008');
      final minor = empty().withBirthDate(0, '21.09.2008');

      expect(adult.ageOf(adult.children.single), (years: 18, isMinor: false));
      expect(minor.ageOf(minor.children.single), (years: 17, isMinor: true));
    });

    test('недописанная, несуществующая или будущая дата — возраста нет', () {
      for (final text in <String>['02.03', '31.02.2024', '01.01.2027']) {
        final form = empty().withBirthDate(0, text);

        expect(form.ageOf(form.children.single), isNull, reason: text);
      }
    });

    test('доля по закону — от несовершеннолетних с ФИО и датой', () {
      final one = empty()
          .withFullName(0, 'Артём')
          .withBirthDate(0, '02.03.2018');
      final two = one
          .added()
          .withFullName(1, 'Вера')
          .withBirthDate(1, '01.01.2020');
      final withAdult = one
          .added()
          .withFullName(1, 'Илья')
          .withBirthDate(1, '20.09.2008');
      // Карточка без ФИО не считается.
      final unfinished = one.added().withBirthDate(1, '01.01.2020');

      expect(one.legalShare, '1/4');
      expect(two.legalShare, '1/3');
      expect(withAdult.legalShare, '1/4');
      expect(unfinished.legalShare, '1/4');
    });

    test('все совершеннолетние — доли нет', () {
      final form = empty()
          .withFullName(0, 'Илья')
          .withBirthDate(0, '01.01.2000');

      expect(form.legalShare, isNull);
    });
  });

  group('черновик', () {
    test('подменяет только секцию детей, в порядке карточек', () {
      const draft = IntakeDraft(
        parties: PartiesDraft(creditorFullName: 'Иванова'),
      );
      final form = empty()
          .withFullName(0, ' Артём ')
          .withBirthDate(0, '02.03.2018')
          .added()
          .withFullName(1, 'Вера');

      final applied = form.applyTo(draft);

      expect(applied.children, <ChildDraft>[
        ChildDraft(fullName: 'Артём', birthDate: DateTime(2018, 3, 2)),
        const ChildDraft(fullName: 'Вера'),
      ]);
      expect(applied.parties, draft.parties);
    });
  });
}
