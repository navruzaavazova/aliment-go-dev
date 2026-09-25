import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/storage/reference_storage_key.dart';

/// Кэш банка вопросов — одной JSON-строкой в `LocalStorage`: ПДн в банке нет.
///
/// Кэш — удобство: битый читается как «кэша нет» и стирается, сбой записи
/// уходит в лог, а не наверх.
abstract interface class QuestionBankLocalDataSource {
  /// Закэшированный банк; нет или битый — `null`.
  Future<QuestionBankResponse?> read();

  Future<void> write(QuestionBankResponse bank);
}

class QuestionBankLocalDataSourceImpl implements QuestionBankLocalDataSource {
  const QuestionBankLocalDataSourceImpl({
    required this._localStorage,
    required this._logger,
  });

  final LocalStorage _localStorage;
  final Logger _logger;

  static const _key = ReferenceStorageKey.questionBank;

  @override
  Future<QuestionBankResponse?> read() async {
    final raw = _localStorage.getString(_key);
    if (raw == null) return null;

    try {
      return QuestionBankResponse.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Кэш банка вопросов не разобран — стираем',
      );
      await _remove();

      return null;
    }
  }

  @override
  Future<void> write(QuestionBankResponse bank) async {
    try {
      await _localStorage.setString(_key, jsonEncode(bank.toJson()));
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Кэш банка вопросов не записан',
      );
    }
  }

  Future<void> _remove() async {
    try {
      await _localStorage.remove(_key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Кэш банка вопросов не стёрт');
    }
  }
}
