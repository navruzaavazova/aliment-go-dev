import 'package:common_base/src/di/di_resolver.dart';
import 'package:get_it/get_it.dart';
import 'package:meta/meta.dart';

final GetIt _getIt = GetIt.instance;

/// DI-модуль экрана/фичи: регистрирует зависимости в собственном скоупе get_it.
///
/// Скоупы считают ссылки: N × [pushScope] → N × [popScope], реальный drop —
/// на последнем pop. `GetIt.dropScope(name)` в get_it 9 дропает только
/// именованный скоуп (без каскада), так что свой скоуп на таб допустим;
/// общие для табов зависимости регистрирует родитель (см. `docs/code_rules/di.md`).
abstract class BaseDiModule implements DiResolver {
  const BaseDiModule({this.dependencies = const []});

  /// Модули, которые инициализируются в том же скоупе перед этим.
  final List<BaseDiModule> dependencies;

  String get scopeName => runtimeType.toString();

  /// Запущенные скоупы с подсчётом ссылок.
  static final Map<String, int> _launchedScopes = {};

  /// Дропы скоупов, которые ещё не завершились. `DiScopeWidget.dispose`
  /// не ждёт свой [popScope] (dispose синхронный), а `GetIt.reset()` ходит
  /// по своему списку скоупов по индексам с `await` внутри: скоуп, покинувший
  /// список между этими await, роняет сброс `RangeError`ом. Отсюда —
  /// [resetDi] ждёт незавершённые дропы.
  static final Set<Future<void>> _pendingPops = {};

  /// Регистрация в текущем скоупе, без создания нового
  /// (core-модуль приложения, [dependencies]).
  void init() {
    for (final dependency in dependencies) {
      dependency.init();
    }
    initModule(_getIt);
  }

  Future<void> initAsync() async {
    init();
    await _getIt.allReady();
  }

  /// Регистрации модуля. Группируй по слоям: data / domain / presentation.
  void initModule(GetIt getIt);

  /// Хук перед реальным дропом скоупа (вызывается один раз, не на каждый pop).
  void onPopScope(GetIt getIt) {}

  void pushScope() {
    final count = _launchedScopes[scopeName];
    if (count == null) {
      // init внутри pushNewScope (guard get_it); счётчик — после успешного
      // init: упавшая регистрация не оставит скоуп «запущенным».
      _getIt.pushNewScope(scopeName: scopeName, init: (_) => init());
      _launchedScopes[scopeName] = 1;
    } else {
      _launchedScopes[scopeName] = count + 1;
    }
  }

  Future<BaseDiModule> pushScopeAsync() async {
    pushScope();
    await _getIt.allReady();

    return this;
  }

  Future<void> popScope() async {
    final count = _launchedScopes[scopeName];
    if (count == null || count == 0) {
      throw StateError('Scope "$scopeName" is not launched');
    }

    if (count > 1) {
      _launchedScopes[scopeName] = count - 1;

      return;
    }

    onPopScope(_getIt);
    _launchedScopes.remove(scopeName);

    // Дроп регистрируем до await: тот, кто сбрасывает DI, должен увидеть его
    // даже если этот pop никто не ждёт.
    final drop = _getIt.dropScope(scopeName);
    _pendingPops.add(drop);
    try {
      await drop;
    } finally {
      _pendingPops.remove(drop);
    }
  }

  @override
  bool isRegistered<T extends Object>({String? instanceName}) =>
      _getIt.isRegistered<T>(instanceName: instanceName);

  @override
  T get<T extends Object>({
    String? instanceName,
    Object? param1,
    Object? param2,
  }) =>
      _getIt.get<T>(instanceName: instanceName, param1: param1, param2: param2);

  /// Точка входа приложения: core-модуль регистрируется в базовом скоупе.
  static Future<void> initDi(BaseDiModule coreDiModule) async {
    coreDiModule.init();
    await _getIt.allReady();
  }

  /// Полный сброс DI: регистрации, скоупы и их счётчики. Продакшн-сценарий —
  /// рестарт приложения из дебаг-меню; после сброса обязателен новый [initDi].
  ///
  /// Вызывать, когда старое дерево виджетов уже размонтировано: `popScope`
  /// в `DiScopeWidget.dispose` не ожидается, и сброс до конца кадра оставил бы
  /// счётчики от мёртвых экранов.
  static Future<void> resetDi() async {
    await _awaitPendingPops();
    await _getIt.reset();
    _launchedScopes.clear();
  }

  /// Ждёт дропы скоупов, запущенные без `await` (см. [_pendingPops]).
  /// Ошибки дропа глотаем: упавший pop не должен отменить рестарт —
  /// сброс всё равно вычистит скоуп.
  static Future<void> _awaitPendingPops() async {
    // Пока ждём одни дропы, размонтирование дерева могло начать другие.
    while (_pendingPops.isNotEmpty) {
      await Future.wait(
        _pendingPops.map((pop) => pop.catchError((Object _) {})).toList(),
      );
    }
  }

  /// Сброс счётчиков скоупов — только для тестов, вместе с `GetIt.I.reset()`.
  @visibleForTesting
  static void resetLaunchedScopes() => _launchedScopes.clear();
}
