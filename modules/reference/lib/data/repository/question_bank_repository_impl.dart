import 'package:reference/data/data_source/question_bank_local_data_source.dart';
import 'package:reference/data/data_source/question_bank_remote_data_source.dart';
import 'package:reference/data/mapper/question_bank_mapper.dart';
import 'package:reference/domain/entities/question_bank.dart';
import 'package:reference/domain/repository_interfaces/question_bank_repository.dart';

/// Банк вопросов: кэш, если он есть и перезапрос не нужен, иначе сервер
/// с перезаписью кэша. Ключ кэша — `version` из тела ответа (AG-0014).
class QuestionBankRepositoryImpl implements QuestionBankRepository {
  const QuestionBankRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final QuestionBankRemoteDataSource _remoteDataSource;
  final QuestionBankLocalDataSource _localDataSource;

  @override
  Future<QuestionBank> get({bool refresh = false}) async {
    if (!refresh) {
      final cached = await _localDataSource.read();
      if (cached != null) return cached.toEntity();
    }

    final bank = await _remoteDataSource.get();
    await _localDataSource.write(bank);

    return bank.toEntity();
  }
}
