import 'package:network/network.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/reference_urls.dart';

/// Remote-вызов банка вопросов. Ошибки — `AppFailure` из
/// `NetworkErrorHandler` (D42).
abstract interface class QuestionBankRemoteDataSource {
  /// `GET` [ReferenceUrls.questionBank] — банк целиком.
  Future<QuestionBankResponse> get();
}

class QuestionBankRemoteDataSourceImpl implements QuestionBankRemoteDataSource {
  const QuestionBankRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _bank = ObjectParser(QuestionBankResponse.fromJson);

  @override
  Future<QuestionBankResponse> get() =>
      _restClient.get(ReferenceUrls.questionBank, parser: _bank);
}
