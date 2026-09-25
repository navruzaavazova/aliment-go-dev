import 'package:common_base/storage.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/storage/json_cache.dart';
import 'package:reference/data/storage/reference_storage_key.dart';

/// Кэш банка вопросов.
abstract interface class QuestionBankLocalDataSource {
  /// Закэшированный банк и время получения; нет или битый — `null`.
  Future<CacheEntry<QuestionBankResponse>?> read();

  Future<void> write(QuestionBankResponse value, {required DateTime fetchedAt});
}

class QuestionBankLocalDataSourceImpl extends JsonCache<QuestionBankResponse>
    implements QuestionBankLocalDataSource {
  const QuestionBankLocalDataSourceImpl({
    required super.localStorage,
    required super.logger,
  });

  @override
  StorageKey get key => ReferenceStorageKey.questionBank;

  @override
  String get name => 'банка вопросов';

  @override
  QuestionBankResponse decode(Map<String, dynamic> json) =>
      QuestionBankResponse.fromJson(json);

  @override
  Map<String, dynamic> encode(QuestionBankResponse value) => value.toJson();
}
