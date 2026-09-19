import 'dart:async';

import 'package:common_base/di.dart';
import 'package:flutter_test/flutter_test.dart';

class _Dependency extends BaseDiModule {
  const _Dependency();

  @override
  void initModule(GetIt getIt) => getIt.registerSingleton<int>(7);
}

class _ScreenModule extends BaseDiModule {
  _ScreenModule() : super(dependencies: const [_Dependency()]);

  int popScopeCalls = 0;

  @override
  void initModule(GetIt getIt) =>
      getIt.registerFactory<String>(() => 'value-${getIt<int>()}');

  @override
  void onPopScope(GetIt getIt) => popScopeCalls++;
}

class _AsyncModule extends BaseDiModule {
  const _AsyncModule();

  @override
  void initModule(GetIt getIt) =>
      getIt.registerSingletonAsync<double>(() async {
        await Future<void>.delayed(const Duration(milliseconds: 10));

        return 1.5;
      });
}

/// Скоуп с асинхронным диспозером — как реальный экран, где закрываются
/// блоки и сервисы: дроп такого скоупа завершается не в текущем кадре.
class _SlowDisposeModule extends BaseDiModule {
  _SlowDisposeModule(this.id, this.disposeDelay);

  final String id;
  final Duration disposeDelay;

  @override
  String get scopeName => 'slow-$id';

  @override
  void initModule(GetIt getIt) => getIt.registerSingleton<_Resource>(
    _Resource(id),
    instanceName: id,
    dispose: (_) => Future<void>.delayed(disposeDelay),
  );
}

class _Resource {
  const _Resource(this.id);

  final String id;
}

class _BrokenModule extends BaseDiModule {
  _BrokenModule();

  @override
  void initModule(GetIt getIt) {
    getIt.registerSingleton<int>(1);
    throw StateError('init failed');
  }
}

void main() {
  final getIt = GetIt.instance;

  setUp(() async {
    await getIt.reset();
    BaseDiModule.resetLaunchedScopes();
  });

  group('BaseDiModule', () {
    test('pushScope создаёт скоуп, инициализирует dependencies и модуль', () {
      final module = _ScreenModule()..pushScope();

      expect(getIt.currentScopeName, module.scopeName);
      expect(module.isRegistered<String>(), isTrue);
      expect(module.get<String>(), 'value-7');
    });

    test('push×2 → pop×1: скоуп жив; pop×2: скоуп дропнут', () async {
      final module = _ScreenModule()
        ..pushScope()
        ..pushScope();

      await module.popScope();
      expect(module.isRegistered<String>(), isTrue);

      await module.popScope();
      expect(module.isRegistered<String>(), isFalse);
      expect(getIt.hasScope(module.scopeName), isFalse);
    });

    test('повторный pushScope не регистрирует зависимости заново', () {
      final module = _ScreenModule()..pushScope();

      // Повторная регистрация factory<String> бросила бы ArgumentError.
      expect(module.pushScope, returnsNormally);
    });

    test('popScope без pushScope → StateError', () {
      expect(_ScreenModule().popScope(), throwsStateError);
    });

    test('onPopScope вызывается один раз — при реальном дропе', () async {
      final module = _ScreenModule()
        ..pushScope()
        ..pushScope();

      await module.popScope();
      expect(module.popScopeCalls, 0);

      await module.popScope();
      expect(module.popScopeCalls, 1);
    });

    test('экземпляры одного модуля делят скоуп по имени', () async {
      final first = _ScreenModule()..pushScope();
      final second = _ScreenModule()..pushScope();

      await first.popScope();
      expect(second.isRegistered<String>(), isTrue);

      await second.popScope();
      expect(second.isRegistered<String>(), isFalse);
    });

    test('pushScopeAsync ждёт async-синглтоны', () async {
      const module = _AsyncModule();

      await module.pushScopeAsync();

      expect(module.get<double>(), 1.5);
    });

    test(
      'initDi регистрирует core-модуль в базовом скоупе и ждёт allReady',
      () async {
        await BaseDiModule.initDi(const _AsyncModule());

        expect(getIt<double>(), 1.5);
        expect(getIt.currentScopeName, 'baseScope');
      },
    );
    test('исключение в init: скоуп не считается запущенным', () {
      final module = _BrokenModule();

      expect(module.pushScope, throwsStateError);
      // До фикса второй push молча «удавался» по счётчику ссылок.
      expect(module.pushScope, throwsStateError);
    });
  });

  group('BaseDiModule.resetDi', () {
    test('сбрасывает регистрации и счётчики скоупов', () async {
      final module = _ScreenModule()..pushScope();

      await BaseDiModule.resetDi();

      expect(getIt.isRegistered<String>(), isFalse);
      expect(getIt.hasScope(module.scopeName), isFalse);
      // Счётчик обнулён: скоуп поднимается заново, а не «уже запущен».
      _ScreenModule().pushScope();
      expect(getIt.isRegistered<String>(), isTrue);
    });

    test('переживает незавершённый popScope из dispose виджета', () async {
      final module = _ScreenModule()..pushScope();

      // DiScopeWidget.dispose делает ровно так — unawaited.
      unawaited(module.popScope());

      await expectLater(BaseDiModule.resetDi(), completes);
      expect(getIt.hasScope(module.scopeName), isFalse);
    });

    // Рестарт из дебаг-меню падал на устройстве `RangeError (length)`:
    // `GetIt.reset()` ходит по своему списку скоупов по индексам с `await`
    // внутри, а незавершённый `dropScope` убирает скоуп из этого же списка.
    // Задержка диспозеров и пауза до сброса перебираются: гонка ловится
    // не на каждом сочетании, но хотя бы одно из девяти её воспроизводит.
    for (var disposeMs = 0; disposeMs <= 2; disposeMs++) {
      for (var pauseMs = 0; pauseMs <= 2; pauseMs++) {
        final name =
            'дожидается дропов скоупов с async-диспозерами '
            '(dispose $disposeMs мс, пауза $pauseMs мс)';

        test(name, () async {
          final delay = Duration(milliseconds: disposeMs);
          final lower = _SlowDisposeModule('a', delay)..pushScope();
          final upper = _SlowDisposeModule('b', delay)..pushScope();

          // Размонтирование дерева: оба DiScopeWidget попают свои скоупы
          // в одном кадре и никто не ждёт результата.
          unawaited(upper.popScope());
          unawaited(lower.popScope());
          await Future<void>.delayed(Duration(milliseconds: pauseMs));

          await expectLater(BaseDiModule.resetDi(), completes);
          expect(getIt.hasScope(upper.scopeName), isFalse);
          expect(getIt.hasScope(lower.scopeName), isFalse);
        });
      }
    }

    test('после resetDi + initDi регистрации живы', () async {
      await BaseDiModule.initDi(const _AsyncModule());

      await BaseDiModule.resetDi();
      await BaseDiModule.initDi(const _AsyncModule());

      expect(getIt<double>(), 1.5);
      expect(getIt.currentScopeName, 'baseScope');
    });
  });
}
