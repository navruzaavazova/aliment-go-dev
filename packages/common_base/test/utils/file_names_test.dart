import 'package:common_base/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FileNames.sanitize', () {
    test('обычное имя — без изменений', () {
      expect(
        FileNames.sanitize('Жалоба начальнику ОСП.docx'),
        'Жалоба начальнику ОСП.docx',
      );
    });

    test('разделители пути — в пробел', () {
      expect(FileNames.sanitize('Жалоба/ОСП.docx'), 'Жалоба ОСП.docx');
      expect(FileNames.sanitize(r'Жалоба\ОСП.docx'), 'Жалоба ОСП.docx');
    });

    test(
      '«../» не выводит из каталога: ни разделителей, ни точек в начале',
      () {
        expect(FileNames.sanitize('../../etc/passwd'), 'etc passwd');
        expect(FileNames.sanitize('..'), FileNames.fallback);
        expect(FileNames.sanitize('.hidden.docx'), 'hidden.docx');
      },
    );

    test('точки внутри имени остаются', () {
      expect(
        FileNames.sanitize('ст. 5.35.1 КоАП.docx'),
        'ст. 5.35.1 КоАП.docx',
      );
    });

    test('управляющие и запрещённые символы — в пробел, пробелы схлопнуты', () {
      expect(
        FileNames.sanitize('Жалоба:\t"срочно"?\n<копия>|\x00\x7F.docx'),
        'Жалоба срочно копия .docx',
      );
    });

    test('пусто после санации — fallback', () {
      expect(FileNames.sanitize(''), FileNames.fallback);
      expect(FileNames.sanitize(r' / \ '), FileNames.fallback);
    });
  });
}
