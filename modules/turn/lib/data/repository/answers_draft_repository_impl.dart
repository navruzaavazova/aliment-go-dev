import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:turn/data/storage/turn_storage_key.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';

/// Черновик S7 — одной JSON-строкой в `LocalStorage`: ПДн в нём нет,
/// поэтому без `SecureStorage` и метки установки, как у S5.
///
/// Очереди записей тоже нет: `LocalStorage` читается синхронно, и каждая
/// правка — чтение, правка и `setString` без `await` между ними, — атомарна
/// для однопоточного Dart.
class AnswersDraftRepositoryImpl implements AnswersDraftRepository {
  const AnswersDraftRepositoryImpl({
    required this._localStorage,
    required this._logger,
  });

  final LocalStorage _localStorage;
  final Logger _logger;

  static const _key = TurnStorageKey.answersDraft;

  @override
  Future<AnswersDraft?> read(String turnId) async {
    final draft = await _load();

    return draft?.turnId == turnId ? draft : null;
  }

  @override
  Future<void> saveChoices(String turnId, Map<String, AnswerChoice> choices) =>
      _update(turnId, (stored) {
        final draft = stored ?? AnswersDraft(turnId: turnId);

        return draft.withChoices(choices);
      });

  @override
  Future<void> markSending(AnswersDraft draft) =>
      _update(draft.turnId, (_) => draft);

  @override
  Future<void> forgetSending(String turnId) =>
      _update(turnId, (stored) => stored?.withoutSending());

  @override
  Future<void> remove(String turnId) async {
    final stored = await _load();
    if (stored?.turnId == turnId) await _remove();
  }

  @override
  Future<void> clear() => _remove();

  /// Правка черновика хода [turnId]: черновик другого хода [change] видит
  /// как `null` и затирается. `null` из [change] — стереть.
  Future<void> _update(
    String turnId,
    AnswersDraft? Function(AnswersDraft? stored) change,
  ) async {
    final loaded = await _load();
    final draft = change(loaded?.turnId == turnId ? loaded : null);
    if (draft == null) return _remove();

    try {
      await _localStorage.setString(_key, jsonEncode(draft.toJson()));
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик ответов не записан');
    }
  }

  /// Черновик; битый стирается и читается как «черновика нет».
  Future<AnswersDraft?> _load() async {
    final raw = _localStorage.getString(_key);
    if (raw == null) return null;

    try {
      return AnswersDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик ответов не разобран — стираем',
      );
      await _remove();

      return null;
    }
  }

  Future<void> _remove() async {
    try {
      await _localStorage.remove(_key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик ответов не стёрт');
    }
  }
}
