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

  group('appendAssumptionCorrection', () {
    const assumption = 'Исходим из того, что должник не работает официально.';
    const line = 'Неверно: $assumption';

    test('к тексту — пустая строка и «Неверно: …»', () {
      expect(appendAssumptionCorrection(text, assumption), '$text\n\n$line');
    });

    test('хвостовые пробелы и переводы строк текста срезаются', () {
      expect(
        appendAssumptionCorrection('$text \n\n\n', assumption),
        '$text\n\n$line',
      );
    });

    test('пустое поле — только строка', () {
      expect(appendAssumptionCorrection('', assumption), line);
      expect(appendAssumptionCorrection(' \n ', assumption), line);
    });

    test('допущение без пробелов по краям', () {
      expect(
        appendAssumptionCorrection(text, '  $assumption\n'),
        '$text\n\n$line',
      );
    });

    test('такая строка уже есть — текст как был', () {
      final once = '$text\n\n$line\nНа самом деле работает на заводе.';

      expect(appendAssumptionCorrection(once, assumption), once);
      expect(
        appendAssumptionCorrection('$text\n\n  $line ', assumption),
        '$text\n\n  $line ',
      );
    });

    test('строка внутри другой — не дубль', () {
      final longer = '$text\n\nНеверно: $assumption И ещё.';

      expect(
        appendAssumptionCorrection(longer, assumption),
        '$longer\n\n$line',
      );
    });

    test('разные допущения подряд — обе строки', () {
      const other = 'Исходим из того, что производство не окончено.';
      final both = appendAssumptionCorrection(
        appendAssumptionCorrection(text, assumption),
        other,
      );

      expect(both, '$text\n\n$line\n\nНеверно: $other');
    });

    test('пустое допущение — текст как был', () {
      expect(appendAssumptionCorrection(text, '  '), text);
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

  group('SituationHint.visible (D73)', () {
    test('возбуждено — без «Не возбуждено» и «окончено», порядок прежний', () {
      expect(SituationHint.visible(SituationHintSet.withoutStatus), [
        SituationHint.bailiffInactive,
        SituationHint.hidesIncome,
        SituationHint.debtorHiding,
      ]);
    });

    test('производства нет — чипс нет', () {
      expect(SituationHint.visible(SituationHintSet.none), isEmpty);
    });

    test('статус неизвестен — все пять', () {
      expect(SituationHint.visible(SituationHintSet.all), SituationHint.values);
    });
  });
}
