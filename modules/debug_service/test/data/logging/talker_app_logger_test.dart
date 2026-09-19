import 'package:debug_service/data/logging/app_talker.dart';
import 'package:debug_service/data/logging/talker_app_logger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talker/talker.dart';

void main() {
  late Talker talker;
  late TalkerAppLogger logger;

  setUp(() {
    talker = createAppTalker(isDebugAvailable: true);
    logger = TalkerAppLogger(talker);
  });

  group('TalkerAppLogger', () {
    test('уровни контракта ложатся на уровни Talker', () {
      logger
        ..debug('отладка')
        ..info('информация')
        ..warning('предупреждение');

      expect(talker.history.map((data) => data.logLevel), [
        LogLevel.debug,
        LogLevel.info,
        LogLevel.warning,
      ]);
      expect(talker.history.map((data) => data.message), [
        'отладка',
        'информация',
        'предупреждение',
      ]);
    });

    test('warning сохраняет ошибку и стек', () {
      final error = Exception('деградация');

      logger.warning(
        'нет ответа',
        error: error,
        stackTrace: StackTrace.current,
      );

      final data = talker.history.single;
      expect(data.exception, error);
      expect(data.stackTrace, isNotNull);
    });

    test('error попадает в ленту как ошибка со стеком', () {
      final error = StateError('сломалось');

      logger.error(error, StackTrace.current, message: 'при загрузке каталога');

      final data = talker.history.single;
      expect(data, isA<TalkerError>());
      expect(data.error, error);
      expect(data.stackTrace, isNotNull);
      expect(data.message, contains('при загрузке каталога'));
    });
  });

  group('createAppTalker', () {
    test('без доступного дебага история не копится', () {
      final prodTalker = createAppTalker(isDebugAvailable: false);

      TalkerAppLogger(prodTalker).info('старт');

      expect(prodTalker.history, isEmpty);
    });

    test('observer получает логи — точка для крэш-провайдера', () {
      final observer = _RecordingObserver();
      final observed = createAppTalker(
        isDebugAvailable: true,
        observer: observer,
      );

      TalkerAppLogger(observed)
        ..info('старт')
        ..error(StateError('упало'), StackTrace.current);

      expect(observer.logs, isNotEmpty);
      expect(observer.errors, hasLength(1));
    });
  });
}

class _RecordingObserver extends TalkerObserver {
  final List<TalkerData> logs = [];
  final List<TalkerError> errors = [];

  @override
  void onLog(TalkerData log) => logs.add(log);

  @override
  void onError(TalkerError err) => errors.add(err);
}
