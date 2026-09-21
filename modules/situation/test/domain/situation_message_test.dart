import 'package:flutter_test/flutter_test.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/situation_limits.dart';
import 'package:situation/domain/situation_message.dart';

void main() {
  const text = 'Пристав за год ничего не сделал, должник не платит.';

  group('composeSituationMessage', () {
    test('без чипсов — текст без пробелов по краям', () {
      expect(composeSituationMessage('  $text\n', const {}), text);
    });

    test('чипсы — пустая строка и нумерованный список', () {
      expect(
        composeSituationMessage(text, const {SituationHint.bailiffInactive}),
        '$text\n\n1. Пристав бездействует',
      );
    });

    test('порядок — как чипсы на экране, а не как нажимали', () {
      final message = composeSituationMessage(text, {
        SituationHint.proceedingsClosed,
        SituationHint.bailiffInactive,
        SituationHint.debtorHiding,
      });

      expect(
        message,
        '$text\n\n'
        '1. Пристав бездействует\n'
        '2. Должник скрывается\n'
        '3. Производство окончено',
      );
    });

    test('2000 символов и все чипсы укладываются в 2200 контракта (D49)', () {
      final full = List<String>.filled(SituationLimits.maxLength, 'а').join();
      final message = composeSituationMessage(
        full,
        SituationHint.values.toSet(),
      );

      expect(SituationLimits.lengthOf(message), lessThanOrEqualTo(2200));
    });
  });

  group('SituationLimits', () {
    String text(int length) => List<String>.filled(length, 'а').join();

    test('40 символов без пробелов по краям — хватает', () {
      expect(SituationLimits.isLongEnough(text(39)), isFalse);
      expect(SituationLimits.isLongEnough(text(40)), isTrue);
      expect(SituationLimits.isLongEnough('   ${text(39)}   '), isFalse);
    });

    test('2000 — в пределе поля, 2001 — нет', () {
      expect(SituationLimits.fitsField(text(2000)), isTrue);
      expect(SituationLimits.fitsField(text(2001)), isFalse);
    });
  });
}
