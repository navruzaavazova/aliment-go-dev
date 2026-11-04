import 'package:core_contracts/core_contracts.dart';
import 'package:reference/data/data_source/question_bank_local_data_source.dart';
import 'package:reference/data/data_source/question_bank_remote_data_source.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question_bank.dart';
import 'package:reference/domain/repository_interfaces/question_bank_repository.dart';

/// Банк вопросов: свежий кэш, если перезапрос не нужен, иначе сервер
/// с перезаписью кэша (AG-0014).
///
/// Кэш живёт `CacheEntry.ttl`, пока не сверяется с `/meta` (D54): протух —
/// перезапрос; сервер не ответил — старый кэш, он лучше ошибки. `refresh`
/// (в ответе хода id, которого в кэше нет) старым кэшем не обойти — ошибка
/// уходит наверх.
class QuestionBankRepositoryImpl implements QuestionBankRepository {
  const QuestionBankRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
    required this._clock,
  });

  final QuestionBankRemoteDataSource _remoteDataSource;
  final QuestionBankLocalDataSource _localDataSource;
  final AppClock _clock;

  @override
  Future<QuestionBank> get({bool refresh = false}) async {
    final now = _clock.now();
    final cached = await _localDataSource.read();
    // Кэш без `blocks` записан клиентом до AG-0037 — без блоков и `show_if`,
    // как протухший.
    if (!refresh &&
        cached != null &&
        cached.isFreshAt(now) &&
        cached.value.hasBlocks) {
      return cached.value.toEntity();
    }

    try {
      final bank = (await _remoteDataSource.get()).withBlocks();
      await _localDataSource.write(bank, fetchedAt: now);

      return bank.toEntity();
    } on AppFailure {
      if (refresh || cached == null) rethrow;

      return cached.value.toEntity();
    }
  }
}
