import 'package:documents/presentation/bloc/document_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_fixture.dart';

/// S9 завершённого дела (AG-0031, Д-111): собрать и скачать можно,
/// отметить и дозаполнить дело — нет; реквизиты взыскателя вводятся.
void main() {
  DocumentState state({required bool isReadOnly}) => DocumentState(
    target: DocumentFixture.markTarget,
    phase: DocumentPhase.fill,
    isReadOnly: isReadOnly,
  );

  test('поля дела — только для чтения, реквизиты взыскателя — нет', () {
    final s = state(isReadOnly: true);

    expect(s.isFieldLocked(DocumentFixture.property), isTrue);
    expect(s.isFieldLocked(DocumentFixture.passportNumber), isFalse);
    expect(
      state(isReadOnly: false).isFieldLocked(DocumentFixture.property),
      isFalse,
    );
  });

  test('пустое обязательное поле дела — «Собрать» неактивна', () {
    final s = DocumentState(
      target: DocumentFixture.markTarget,
      phase: DocumentPhase.fill,
      fields: DocumentFixture.arrestFields,
      texts: const {'debtor_profile.known_property': 'Квартира'},
      isReadOnly: true,
    );

    expect(s.canBuild, isFalse);
  });

  test('не хватает только реквизитов — после ввода собрать можно', () {
    final s = DocumentState(
      target: DocumentFixture.piiTarget,
      phase: DocumentPhase.fill,
      fields: DocumentFixture.piiFields,
      texts: {for (final field in DocumentFixture.piiFields) field.field: '1'},
      isReadOnly: true,
    );

    expect(s.canBuild, isTrue);
  });

  test('собран — плашки «Отметить» нет', () {
    final active = DocumentState(target: DocumentFixture.markTarget)
        .withFile(DocumentFixture.file);
    final archived = DocumentState(
      target: DocumentFixture.markTarget,
      isReadOnly: true,
    ).withFile(DocumentFixture.file);

    expect(active.canMark, isTrue);
    expect(archived.canMark, isFalse);
  });
}
