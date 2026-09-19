import 'package:common_base/bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:talker/talker.dart';
import 'package:talker_bloc_logger/talker_bloc_logger.dart';

/// Максимум записей в ленте: длинная сессия QA не должна съесть память,
/// старые записи вытесняются.
const int _maxHistoryItems = 1000;

/// Единственный [Talker] процесса. Создаётся до DI и переживает рестарт:
/// на него ссылаются глобальные `Bloc.observer` и обработчики ошибок.
///
/// [observer] — точка подключения внешнего приёмника (крашлитика). Лента пишет
/// всё без маскирования (D39), поэтому приёмник подключается только
/// с фильтрацией ПДн — иначе они уйдут с устройства (CLAUDE.md, запрет 2).
Talker createAppTalker({
  required bool isDebugAvailable,
  TalkerObserver? observer,
}) => Talker(
  observer: observer,
  settings: TalkerSettings(
    // История нужна только ленте: в prod её никто не открывает.
    useHistory: isDebugAvailable,
    // ignore: avoid_redundant_argument_values, явная граница памяти, не зависим от дефолта Talker
    maxHistoryItems: _maxHistoryItems,
    // ignore: avoid_redundant_argument_values, kDebugMode — константа окружения, в release false
    useConsoleLogs: kDebugMode,
  ),
);

/// Необработанные ошибки Flutter и Dart — в ленту.
///
/// `PlatformDispatcher.onError` возвращает «ошибка обработана»: в dev-сборке
/// движок больше ничего с ошибкой не делает — она осталась в ленте, и этого
/// достаточно. В prod возвращаем `false`: обработка остаётся дефолтной
/// (печать в консоль, а позже — крэш-провайдер).
void attachTalkerErrorHandlers(
  Talker talker, {
  required bool isDebugAvailable,
}) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    talker.handle(details.exception, details.stack, details.summary.toString());
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    talker.handle(error, stackTrace);

    return isDebugAvailable;
  };
}

/// События, переходы и ошибки блоков — в ту же ленту.
/// Без full-data: стейты и эвенты целиком забивают ленту на первом же экране.
BlocObserver createTalkerBlocObserver(Talker talker) => TalkerBlocObserver(
  talker: talker,
  settings: const TalkerBlocLoggerSettings(
    printEventFullData: false,
    printStateFullData: false,
  ),
);
