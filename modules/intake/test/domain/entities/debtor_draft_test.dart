import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';

void main() {
  final filled = DebtorDraft(
    wanted: YesNoUnknown.no,
    hidingSigns: HidingSigns.selfHiding,
    employment: Employment.officialAndPension,
    hasProperty: HasProperty.both,
    newMarriage: YesNoUnknown.yes,
    spouseProperty: YesNoUnknown.yes,
    spousePropertyKinds: const [
      SpousePropertyKind.car,
      SpousePropertyKind.land,
    ],
    drivesCar: YesNoUnknown.unknown,
    administrativeStatus: YesNoUnknown.yes,
    administrativeDate: DateTime.parse('2024-02-20'),
    worksServed: WorksServed.no,
    criminalStatus: YesNoUnknown.no,
    documentsOnHand: const [DocumentOnHand.openingOrder],
  );

  group('DebtorDraft — скрытое ветвлением стирается в черновике (D47)', () {
    test('розыск «да» и снятый ответ стирают признаки сокрытия', () {
      expect(filled.withWanted(YesNoUnknown.yes).hidingSigns, isNull);
      expect(filled.withWanted(null).hidingSigns, isNull);
    });

    test('розыск «нет» и «не знаю» признаки сокрытия оставляют', () {
      expect(
        filled.withWanted(YesNoUnknown.unknown).hidingSigns,
        HidingSigns.selfHiding,
      );
      expect(filled.withWanted(YesNoUnknown.no), filled);
    });

    test('брак не «да» стирает имущество супруги и его виды', () {
      for (final answer in [YesNoUnknown.no, YesNoUnknown.unknown, null]) {
        final next = filled.withNewMarriage(answer);

        expect(next.newMarriage, answer);
        expect(next.spouseProperty, isNull);
        expect(next.spousePropertyKinds, isNull);
      }
    });

    test('имущество супруги не «да» стирает только виды', () {
      for (final answer in [YesNoUnknown.no, YesNoUnknown.unknown, null]) {
        final next = filled.withSpouseProperty(answer);

        expect(next.newMarriage, YesNoUnknown.yes);
        expect(next.spouseProperty, answer);
        expect(next.spousePropertyKinds, isNull);
      }
    });

    test('5.35.1 не «да» стирает дату, работы и 157 УК', () {
      for (final answer in [YesNoUnknown.no, YesNoUnknown.unknown, null]) {
        final next = filled.withAdministrative(answer);

        expect(next.administrativeStatus, answer);
        expect(next.administrativeDate, isNull);
        expect(next.worksServed, isNull);
        // `no` не подставляем: 157 УК без 5.35.1 — решать клиенту.
        expect(next.criminalStatus, isNull);
      }
    });

    test('стёртое не возвращается, когда ветку открывают снова', () {
      final reopened = filled
          .withAdministrative(YesNoUnknown.no)
          .withAdministrative(YesNoUnknown.yes)
          .withNewMarriage(YesNoUnknown.no)
          .withNewMarriage(YesNoUnknown.yes);

      expect(reopened.administrativeDate, isNull);
      expect(reopened.worksServed, isNull);
      expect(reopened.criminalStatus, isNull);
      expect(reopened.spouseProperty, isNull);
      expect(reopened.spousePropertyKinds, isNull);
    });

    test('ответ в закрытой ветке не пишется', () {
      const draft = DebtorDraft(wanted: YesNoUnknown.yes);

      expect(draft.withHidingSigns(HidingSigns.no).hidingSigns, isNull);
      expect(draft.withSpouseProperty(YesNoUnknown.yes).spouseProperty, isNull);
      expect(draft.withWorksServed(WorksServed.yes).worksServed, isNull);
      expect(draft.withCriminal(YesNoUnknown.yes).criminalStatus, isNull);
      expect(
        draft.withAdministrativeDate(DateTime(2024)).administrativeDate,
        isNull,
      );
      expect(
        draft
            .toggleSpousePropertyKind(SpousePropertyKind.car)
            .spousePropertyKinds,
        isNull,
      );
    });

    test('ответы без ветвления друг друга не трогают', () {
      final next = filled
          .withEmployment(null)
          .withHasProperty(HasProperty.no)
          .withDrivesCar(YesNoUnknown.yes);

      expect(next.employment, isNull);
      expect(next.hasProperty, HasProperty.no);
      expect(next.drivesCar, YesNoUnknown.yes);
      expect(next.hidingSigns, filled.hidingSigns);
      expect(next.spousePropertyKinds, filled.spousePropertyKinds);
      expect(next.worksServed, filled.worksServed);
      expect(next.documentsOnHand, filled.documentsOnHand);
    });
  });

  group('DebtorDraft — видимость зависимых вопросов', () {
    test('пустой шаг — зависимых вопросов нет', () {
      const draft = DebtorDraft();

      expect(draft.showsHidingSigns, isFalse);
      expect(draft.showsSpouseProperty, isFalse);
      expect(draft.showsSpouseKinds, isFalse);
      expect(draft.showsAdministrativeDetails, isFalse);
      expect(draft.hasNoDocuments, isFalse);
    });

    test('всё раскрыто', () {
      expect(filled.showsHidingSigns, isTrue);
      expect(filled.showsSpouseProperty, isTrue);
      expect(filled.showsSpouseKinds, isTrue);
      expect(filled.showsAdministrativeDetails, isTrue);
    });

    test('признаки сокрытия — при розыске «нет» и «не знаю», не при «да»', () {
      expect(
        const DebtorDraft(wanted: YesNoUnknown.unknown).showsHidingSigns,
        isTrue,
      );
      expect(
        const DebtorDraft(wanted: YesNoUnknown.yes).showsHidingSigns,
        isFalse,
      );
    });
  });

  group('DebtorDraft — виды имущества супруги', () {
    const married = DebtorDraft(
      newMarriage: YesNoUnknown.yes,
      spouseProperty: YesNoUnknown.yes,
    );

    test('отметки встают в порядке списка клиента', () {
      final draft = married
          .toggleSpousePropertyKind(SpousePropertyKind.dacha)
          .toggleSpousePropertyKind(SpousePropertyKind.car);

      expect(draft.spousePropertyKinds, [
        SpousePropertyKind.car,
        SpousePropertyKind.dacha,
      ]);
    });

    test('сняли последнюю отметку — null, пустого списка нет', () {
      final draft = married
          .toggleSpousePropertyKind(SpousePropertyKind.house)
          .toggleSpousePropertyKind(SpousePropertyKind.house);

      expect(draft.spousePropertyKinds, isNull);
    });
  });

  group('DebtorDraft — документы на руках и «Ничего нет»', () {
    test('ничего не отмечено — null: ответа нет', () {
      expect(const DebtorDraft().documentsOnHand, isNull);
    });

    test('«Ничего нет» — пустой список', () {
      final draft = const DebtorDraft().withNoDocuments(isNone: true);

      expect(draft.documentsOnHand, isEmpty);
      expect(draft.hasNoDocuments, isTrue);
    });

    test('«Ничего нет» снимает отмеченные документы', () {
      final draft = filled
          .toggleDocument(DocumentOnHand.other)
          .withNoDocuments(isNone: true);

      expect(draft.documentsOnHand, isEmpty);
    });

    test('отметка документа снимает «Ничего нет»', () {
      final draft = const DebtorDraft()
          .withNoDocuments(isNone: true)
          .toggleDocument(DocumentOnHand.debtCalc);

      expect(draft.documentsOnHand, [DocumentOnHand.debtCalc]);
      expect(draft.hasNoDocuments, isFalse);
    });

    test('сняли «Ничего нет» — ответа снова нет', () {
      final draft = const DebtorDraft()
          .withNoDocuments(isNone: true)
          .withNoDocuments(isNone: false);

      expect(draft.documentsOnHand, isNull);
    });

    test('сняли последний документ — ответа нет, а не «Ничего нет»', () {
      final draft = const DebtorDraft()
          .toggleDocument(DocumentOnHand.refusals)
          .toggleDocument(DocumentOnHand.refusals);

      expect(draft.documentsOnHand, isNull);
      expect(draft.hasNoDocuments, isFalse);
    });

    test('документы встают в порядке списка клиента', () {
      final draft = const DebtorDraft()
          .toggleDocument(DocumentOnHand.other)
          .toggleDocument(DocumentOnHand.openingOrder)
          .toggleDocument(DocumentOnHand.refusals);

      expect(draft.documentsOnHand, [
        DocumentOnHand.openingOrder,
        DocumentOnHand.refusals,
        DocumentOnHand.other,
      ]);
    });
  });

  group('DebtorDraft JSON', () {
    test('round trip: три состояния документов переживают перезапуск', () {
      final none = const DebtorDraft().withNoDocuments(isNone: true);

      expect(DebtorDraft.fromJson(filled.toJson()), filled);
      expect(DebtorDraft.fromJson(none.toJson()).documentsOnHand, isEmpty);
      expect(
        DebtorDraft.fromJson(const DebtorDraft().toJson()).documentsOnHand,
        isNull,
      );
    });

    test('пустая секция читается пустым шагом', () {
      expect(DebtorDraft.fromJson(const {}), const DebtorDraft());
    });

    test('ключи — snake_case, значения — контракта', () {
      final json = filled.toJson();

      expect(json['employment'], 'official_and_pension');
      expect(json['hiding_signs'], 'self_hiding');
      expect(json['spouse_property_kinds'], ['car', 'land']);
      expect(json['administrative_date'], '2024-02-20');
      expect(json['documents_on_hand'], ['opening_order']);
      expect(json['works_served'], 'no');
    });

    // Старый черновик — пустой ответ, «не знаю» — «не знаю».
    test('6.2 без «Частично» и «Не назначали» (К-36 б, D84)', () {
      for (final legacy in ['partial', 'not_assigned', 'reopened']) {
        final draft = DebtorDraft.fromJson({
          'administrative_status': 'yes',
          'works_served': legacy,
        });

        expect(draft.worksServed, isNull, reason: legacy);
      }
      expect(
        DebtorDraft.fromJson(const {'works_served': 'unknown'}).worksServed,
        WorksServed.unknown,
      );
      expect(
        DebtorDraft.fromJson(const {'works_served': 'yes'}).worksServed,
        WorksServed.yes,
      );
    });
  });
}
