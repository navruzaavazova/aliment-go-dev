import 'package:case_data/data/service/case_local_reset.dart';
import 'package:case_data/data/service/case_visit_service_impl.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLogger extends Mock implements Logger {}

class _FakeLocalStorage implements LocalStorage {
  final Map<String, String> values = {};
  bool failWrites = false;

  @override
  bool? getBool(StorageKey key) => null;

  @override
  Future<void> setBool(StorageKey key, bool value) async {}

  @override
  String? getString(StorageKey key) => values[key.key];

  @override
  Future<void> setString(StorageKey key, String value) async {
    if (failWrites) throw StateError('disk full');
    values[key.key] = value;
  }

  @override
  Future<void> remove(StorageKey key) async => values.remove(key.key);
}

class _FixedClock implements AppClock {
  DateTime moment = DateTime.utc(2026, 10, 20, 9);

  @override
  DateTime now() => moment;
}

void main() {
  late _FakeLocalStorage storage;
  late _FixedClock clock;
  late _MockLogger logger;
  late CaseVisitServiceImpl service;

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    storage = _FakeLocalStorage();
    clock = _FixedClock();
    logger = _MockLogger();
    service = CaseVisitServiceImpl(
      localStorage: storage,
      clock: clock,
      logger: logger,
    );
  });

  test('отметок нет — пусто', () async {
    expect(await service.lastOpened(), isEmpty);
  });

  test(
    'отметка — время сейчас, повтор перезаписывает, другие дела целы',
    () async {
      await service.markOpened('case-1');
      clock.moment = DateTime.utc(2026, 10, 20, 10);
      await service.markOpened('case-2');
      clock.moment = DateTime.utc(2026, 10, 20, 11);
      await service.markOpened('case-1');

      expect(await service.lastOpened(), {
        'case-1': DateTime.utc(2026, 10, 20, 11),
        'case-2': DateTime.utc(2026, 10, 20, 10),
      });
    },
  );

  test('хранит только id и время', () async {
    await service.markOpened('case-1');

    expect(storage.values, {
      'case_visits': '{"case-1":"2026-10-20T09:00:00.000Z"}',
    });
  });

  test('битая запись — пусто, лог и стирание', () async {
    storage.values['case_visits'] = 'не json';

    expect(await service.lastOpened(), isEmpty);
    expect(storage.values, isEmpty);
    verify(() => logger.error(any(), any(), message: any(named: 'message')))
        .called(1);
  });

  test('битые отметки — гостевые пометки не стираются', () async {
    await service.markTransferred('case-1');
    storage.values['case_visits'] = 'не json';

    expect(await service.lastOpened(), isEmpty);
    expect(await service.transferred(), {'case-1'});
  });

  test('сбой записи — лог, не исключение', () async {
    storage.failWrites = true;

    await service.markOpened('case-1');

    verify(
      () => logger.error(any(), any(), message: 'Отметка дела не записана'),
    ).called(1);
  });

  test('две отметки одновременно — обе на месте', () async {
    await Future.wait([
      service.markOpened('case-1'),
      service.markOpened('case-2'),
    ]);

    expect((await service.lastOpened()).keys, {'case-1', 'case-2'});
  });

  test('retainOnly — отметки удалённых дел выкинуты', () async {
    await service.markOpened('case-1');
    await service.markOpened('gone');

    await service.retainOnly({'case-1', 'case-3'});

    expect((await service.lastOpened()).keys, {'case-1'});
  });

  test('forget — отметка и пометка удалённого дела стёрты (AG-0031)', () async {
    await service.markOpened('case-1');
    await service.markOpened('case-2');
    await service.markTransferred('case-1');

    await service.forget('case-1');

    expect((await service.lastOpened()).keys, ['case-2']);
    expect(await service.transferred(), isEmpty);
  });

  test('retainOnly — выкидывать нечего, записи нет', () async {
    await service.markOpened('case-1');
    storage.failWrites = true;

    await service.retainOnly({'case-1'});

    verifyNever(
      () => logger.error(any(), any(), message: 'Отметки дел не почищены'),
    );
  });

  test('clear — отметки стёрты', () async {
    await service.markOpened('case-1');
    await service.clear();

    expect(await service.lastOpened(), isEmpty);
  });

  test('CaseLocalReset — стирает отметки', () async {
    await service.markOpened('case-1');

    await CaseLocalReset(localStorage: storage, logger: logger).clear();

    expect(await service.lastOpened(), isEmpty);
  });

  group('пометка «перенесено из гостя» (D69)', () {
    test('нет — пусто', () async {
      expect(await service.transferred(), isEmpty);
    });

    test('markTransferred — хранит только id', () async {
      await service.markTransferred('case-1');
      await service.markTransferred('case-1');

      expect(await service.transferred(), {'case-1'});
      expect(storage.values['case_transferred'], '["case-1"]');
    });

    test('clearTransferred — снята, последняя — запись стёрта', () async {
      await service.markTransferred('case-1');
      await service.markTransferred('case-2');

      await service.clearTransferred('case-1');
      expect(await service.transferred(), {'case-2'});

      await service.clearTransferred('case-2');
      expect(storage.values.containsKey('case_transferred'), isFalse);
    });

    test('отметка «открыто» пометку не снимает', () async {
      await service.markTransferred('case-1');
      await service.markOpened('case-1');

      expect(await service.transferred(), {'case-1'});
    });

    test('две пометки одновременно — обе на месте', () async {
      await Future.wait([
        service.markTransferred('case-1'),
        service.markTransferred('case-2'),
      ]);

      expect(await service.transferred(), {'case-1', 'case-2'});
    });

    test('битая запись — пусто, лог и стирание', () async {
      storage.values['case_transferred'] = '{not json';

      expect(await service.transferred(), isEmpty);
      expect(storage.values.containsKey('case_transferred'), isFalse);
      verify(
        () => logger.error(any(), any(), message: 'Пометки дел не разобраны'),
      ).called(1);
    });

    test('сбой записи — лог, не исключение', () async {
      storage.failWrites = true;

      await service.markTransferred('case-1');

      verify(
        () => logger.error(any(), any(), message: 'Пометка дела не записана'),
      ).called(1);
    });

    test('retainOnly — пометки удалённых дел выкинуты', () async {
      await service.markTransferred('case-1');
      await service.markTransferred('gone');

      await service.retainOnly({'case-1'});

      expect(await service.transferred(), {'case-1'});
    });

    test('clear и CaseLocalReset — пометки стёрты', () async {
      await service.markTransferred('case-1');
      await service.clear();
      expect(await service.transferred(), isEmpty);

      await service.markTransferred('case-2');
      await CaseLocalReset(localStorage: storage, logger: logger).clear();
      expect(await service.transferred(), isEmpty);
    });
  });
}
