import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plan/domain/plan_quote.dart';

/// Подстановка данных дела в цитату инструкции (D82, SPEC AG-0047 §3).
void main() {
  const template =
      'Прошу сообщить, принято ли на реализацию имущество должника '
      '({{debtor.full_name|ФИО}}), переданное приставом '
      '({{enforcement.osp.name|ОСП}}).';

  test('значения есть — ФИО и ОСП дела; в буфер — без ёлочек', () {
    const facts = Facts(
      debtor: Debtor(fullName: 'Козлов Дмитрий Сергеевич'),
      enforcement: Enforcement(osp: Osp(name: 'Ленинский РОСП г. Самары')),
    );

    final quote = PlanQuote.fill(template, facts);

    expect(
      quote.copy,
      'Прошу сообщить, принято ли на реализацию имущество должника '
      '(Козлов Дмитрий Сергеевич), переданное приставом '
      '(Ленинский РОСП г. Самары).',
    );
    expect(quote.display, '«${quote.copy}»');
    expect(quote.copy, isNot(contains('«')));
  });

  test('значения нет — текст клиента по умолчанию «(ФИО)», «(ОСП)»', () {
    final quote = PlanQuote.fill(template, const Facts());

    expect(quote.copy, contains('должника (ФИО)'));
    expect(quote.copy, contains('приставом (ОСП)'));
  });

  test('пустая строка и пробелы — как нет значения', () {
    const facts = Facts(
      debtor: Debtor(fullName: '   '),
      enforcement: Enforcement(osp: Osp(name: '')),
    );

    final quote = PlanQuote.fill(template, facts);

    expect(quote.copy, contains('(ФИО)'));
    expect(quote.copy, contains('(ОСП)'));
  });

  test('без плейсхолдеров — как есть; ёлочки по краям снимаются', () {
    expect(PlanQuote.fill('«Текст»', const Facts()).copy, 'Текст');
    expect(PlanQuote.fill('Текст', const Facts()).display, '«Текст»');
  });

  test('путь не к строке — по умолчанию', () {
    final quote = PlanQuote.fill(
      '({{debtor|ФИО}}) ({{x.y.z|—}})',
      const Facts(debtor: Debtor(fullName: 'Иванов')),
    );

    expect(quote.copy, '(ФИО) (—)');
  });
}
