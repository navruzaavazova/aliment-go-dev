import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _Key implements StorageKey {
  flag,
  title;

  @override
  String get key => 'test.$name';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorage storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'test.flag': true});
    storage = LocalStorageImpl(await SharedPreferences.getInstance());
  });

  group('LocalStorageImpl', () {
    test('читает значение по ключу StorageKey', () {
      expect(storage.getBool(_Key.flag), isTrue);
    });

    test('отсутствующий ключ → null', () {
      expect(storage.getString(_Key.title), isNull);
      expect(storage.getBool(_Key.title), isNull);
    });

    test('set → get', () async {
      await storage.setString(_Key.title, 'alimentgo');
      await storage.setBool(_Key.flag, false);

      expect(storage.getString(_Key.title), 'alimentgo');
      expect(storage.getBool(_Key.flag), isFalse);
    });

    test('remove удаляет значение', () async {
      await storage.remove(_Key.flag);

      expect(storage.getBool(_Key.flag), isNull);
    });
  });
}
