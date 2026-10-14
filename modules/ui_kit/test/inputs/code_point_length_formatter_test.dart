import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  const formatter = CodePointLengthFormatter(5);

  TextEditingValue value(String text) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  test('длина — в кодовых точках, как у контракта', () {
    // Эмодзи-флаг — одна графема, но две кодовые точки.
    expect(CodePointLengthFormatter.lengthOf('🇷🇺'), 2);
    expect(CodePointLengthFormatter.lengthOf('ёжик'), 4);
  });

  test('ввод в пределе проходит, сверх — обрезается по пределу', () {
    expect(
      formatter.formatEditUpdate(value('abc'), value('abcd')).text,
      'abcd',
    );
    expect(
      formatter.formatEditUpdate(value('abc'), value('abc🇷🇺x')).text,
      'abc🇷🇺',
    );
    expect(
      formatter.formatEditUpdate(value('abcd'), value('abcd🇷🇺')).text,
      'abcd\u{1F1F7}',
    );
  });

  test('на пределе дописать нельзя, стереть можно', () {
    expect(
      formatter.formatEditUpdate(value('abcde'), value('abcdef')).text,
      'abcde',
    );
    expect(
      formatter.formatEditUpdate(value('abcdefg'), value('abcdef')).text,
      'abcdef',
    );
  });
}
