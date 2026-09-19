import 'package:flutter_test/flutter_test.dart';

// tool/ лежит вне lib/, package-импорта у него нет — отсюда относительный путь.
import '../../tool/check_ui_kit.dart'
    show UiKitIssue, banMaterialWidgets, findUiKitIssues;

void main() {
  List<String> messagesOf(String source) =>
      findUiKitIssues(source).map((issue) => issue.message).toList();

  group('findUiKitIssues', () {
    test('код на токенах кита — нарушений нет', () {
      final issues = findUiKitIssues('''
Widget build(BuildContext context) => ColoredBox(
      color: context.alg.primary,
      child: Text('Готово', style: AlgTypography.button),
    );
''');

      expect(issues, isEmpty);
    });

    test('цвет литералом', () {
      final issues = findUiKitIssues(
        'const box = ColoredBox(color: Color(0xFF14161A));',
      );

      expect(issues, hasLength(1));
      expect(issues.single.message, contains('цвет задан напрямую'));
      expect(issues.single.line, 1);
    });

    test('Color.fromARGB и Color.from тоже ловятся', () {
      expect(messagesOf('Color.fromARGB(255, 0, 0, 0);'), hasLength(1));
      expect(
        messagesOf('Color.from(alpha: 1, red: 0, green: 0, blue: 0);'),
        hasLength(1),
      );
    });

    test('палитра Material', () {
      final issues = findUiKitIssues('final c = Colors.red;');

      expect(issues.single.message, contains('палитра Material'));
    });

    test('TextStyle с размером шрифта', () {
      final issues = findUiKitIssues('''
const style = TextStyle(
  color: Colors.black,
  fontSize: 14,
);
''');

      // Два разных нарушения: палитра и размер шрифта.
      expect(issues, hasLength(2));
      expect(
        issues.map((issue) => issue.message).join(),
        contains('размер или начертание шрифта'),
      );
    });

    test('TextStyle без размера и начертания разрешён', () {
      expect(findUiKitIssues('const style = TextStyle(height: 1.5);'), isEmpty);
    });

    test('copyWith с цветом разрешён — это стиль кита', () {
      expect(
        findUiKitIssues(
          'final s = AlgTypography.body.copyWith(color: context.alg.error);',
        ),
        isEmpty,
      );
    });

    test('copyWith и apply со шрифтом — обход правила, ловятся', () {
      for (final source in <String>[
        'final s = AlgTypography.row.copyWith(fontSize: 20);',
        'final s = AlgTypography.body.copyWith(fontWeight: FontWeight.w700);',
        "final s = AlgTypography.body.copyWith(fontFamily: 'Roboto');",
        'final s = AlgTypography.body.apply(fontSizeFactor: 1.2);',
      ]) {
        final messages = messagesOf(source);

        expect(messages, hasLength(1), reason: source);
        expect(messages.single, contains('шрифт переопределён'));
      }
    });

    test('copyWith не у стиля, но без шрифта — не нарушение', () {
      expect(findUiKitIssues('final p = padding.copyWith(top: 8);'), isEmpty);
    });

    test('запрет голого Material включён с экранами по дизайну (D40)', () {
      expect(banMaterialWidgets, isTrue);
      expect(
        findUiKitIssues('const t = TextField();').single.message,
        contains('голый TextField'),
      );
    });

    test('выключенный запрет Material не ищет', () {
      expect(
        findUiKitIssues('const t = TextField();', banMaterial: false),
        isEmpty,
      );
    });

    test('голые Material-компоненты — когда запрет включён', () {
      const source = '''
Column(children: [
  ElevatedButton(onPressed: () {}, child: const Text('Ок')),
  const TextField(),
  Switch(value: true, onChanged: (_) {}),
]);
''';
      final issues = findUiKitIssues(source);

      expect(issues, hasLength(3));
      expect(issues.first.message, contains('голый ElevatedButton'));
    });

    test('именованный конструктор Material-виджета тоже нарушение', () {
      expect(
        findUiKitIssues("TextButton.icon(label: const Text('x'))"),
        hasLength(1),
      );
    });

    test('виджеты кита с похожими именами не задеты', () {
      expect(
        findUiKitIssues('AppButton(label: l, onTap: t); FilterPill(label: l);'),
        isEmpty,
      );
    });

    test('строки и комментарии не считаются кодом', () {
      final issues = findUiKitIssues('''
// Пример из докуменации: Color(0xFF000000) и TextField().
const hint = 'Не пишите Color(0xFF000000) и Colors.red';
/* TextStyle(fontSize: 12) в блочном комментарии */
''');

      expect(issues, isEmpty);
    });

    test('подавление с причиной работает на строке и строкой выше', () {
      final issues = findUiKitIssues('''
final a = Color(0xFF000000); // alg-ignore: экран выше MaterialApp
// alg-ignore: то же самое, но комментарий строкой выше
final b = Color(0xFF000001);
''');

      expect(issues, isEmpty);
    });

    test('причина подавления может занимать несколько строк', () {
      final issues = findUiKitIssues('''
// alg-ignore: разбор цвета из строки, а не оформление — значение
// приходит снаружи, а не выбирается разработчиком
final color = Color(argb);
''');

      expect(issues, isEmpty);
    });

    test('комментарий без alg-ignore подавление не включает', () {
      final issues = findUiKitIssues('''
// просто пояснение
// и ещё одно
final color = Color(0xFF000000);
''');

      expect(issues, hasLength(1));
    });

    test('подавление без причины не работает', () {
      final issues = findUiKitIssues(
        'final a = Color(0xFF000000); // alg-ignore:',
      );

      expect(issues, hasLength(1));
    });

    test('нарушения отдаются по возрастанию строк', () {
      const source = '''
final a = 1;
const t = TextField();
final c = Color(0xFF000000);
''';
      final issues = findUiKitIssues(source);

      expect(issues.map((UiKitIssue issue) => issue.line), <int>[2, 3]);
    });
  });
}
