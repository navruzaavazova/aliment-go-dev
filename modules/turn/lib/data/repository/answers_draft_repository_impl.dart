import 'dart:async';
import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:turn/data/storage/turn_storage_key.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';

/// Черновик S7 в двух хранилищах (D66):
/// - варианты, период и память об отправке — одной JSON-строкой
///   в `LocalStorage`, ПДн там нет;
/// - поля карточек `fields` (работодатель, ПДн) — в `SecureStorage`:
///   `{turn_id, choices: {question_id: {key: text}}, sent: {…}}`.
///
/// Главный — черновик `LocalStorage`: нет его или он другого хода — полей
/// тоже нет, хвост в `SecureStorage` стирается. Метки установки, как у S5,
/// не нужно: после переустановки черновика в `LocalStorage` нет, и поля
/// прошлой установки не прочитаются.
///
/// Битое — «черновика нет», мусор стирается. Сбой записи — в лог: черновик —
/// удобство. В лог идут только типы ошибок: `FormatException` несёт обрывок
/// строки — значения полей.
///
/// Записи идут строго по одной ([_exclusive]): `SecureStorage` асинхронный,
/// а правки летят на каждый ввод. Очередь общая на все экземпляры —
/// репозиторий живёт и в скоупе экрана, и в корне (сброс).
class AnswersDraftRepositoryImpl implements AnswersDraftRepository {
  const AnswersDraftRepositoryImpl({
    required this._localStorage,
    required this._secureStorage,
    required this._logger,
  });

  final LocalStorage _localStorage;
  final SecureStorage _secureStorage;
  final Logger _logger;

  static const _key = TurnStorageKey.answersDraft;
  static const _fieldsKey = TurnStorageKey.answerFields;

  static const _turnIdJson = 'turn_id';
  static const _choicesJson = 'choices';
  static const _sentJson = 'sent';

  static Future<void> _queue = Future<void>.value();

  /// Новая очередь записей — только для widget-тестов: у каждого `testWidgets`
  /// своя fake-зона, и хвост очереди прошлого теста в новой не выполнится.
  @visibleForTesting
  static void resetQueue() => _queue = Future<void>.value();

  @override
  Future<AnswersDraft?> read(String turnId) => _exclusive(() async {
    final draft = await _load(cleanTail: true);

    return draft?.turnId == turnId ? draft : null;
  });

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
  Future<void> remove(String turnId) => _exclusive(() async {
    final stored = await _load();
    if (stored?.turnId == turnId) await _remove();
  });

  @override
  Future<void> clear() => _exclusive(_remove);

  /// Правка черновика хода [turnId]: черновик другого хода [change] видит
  /// как `null` и затирается. `null` из [change] — стереть.
  Future<void> _update(
    String turnId,
    AnswersDraft? Function(AnswersDraft? stored) change,
  ) => _exclusive(() async {
    final loaded = await _load();
    final draft = change(loaded?.turnId == turnId ? loaded : null);
    if (draft == null) return _remove();

    try {
      await _localStorage.setString(_key, jsonEncode(draft.toJson()));
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик ответов не записан');

      return;
    }
    await _writeFields(draft);
  });

  /// Черновик с полями; битый стирается и читается как «черновика нет».
  ///
  /// Черновика нет — хвост полей в `SecureStorage` стирается только при
  /// [cleanTail] (чтение на входе в S7): запись и так перепишет или сотрёт
  /// ключ, лишний поход в keychain на каждое нажатие не нужен.
  Future<AnswersDraft?> _load({bool cleanTail = false}) async {
    final raw = _localStorage.getString(_key);
    if (raw == null) {
      if (cleanTail) await _deleteFields();

      return null;
    }

    final AnswersDraft draft;
    try {
      draft = AnswersDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error,
        stackTrace,
        message: 'Черновик ответов не разобран — стираем',
      );
      await _remove();

      return null;
    }

    return _withFields(draft);
  }

  /// Поля из `SecureStorage` — в выбор черновика. Поля другого хода, битые,
  /// не прочитались — черновик без полей.
  Future<AnswersDraft> _withFields(AnswersDraft draft) async {
    final Map<String, dynamic> json;
    try {
      final raw = await _secureStorage.getValue(_fieldsKey);
      if (raw == null) return draft;
      json = jsonDecode(raw) as Map<String, dynamic>;
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Поля черновика ответов не прочитаны',
      );
      await _deleteFields();

      return draft;
    }

    if (json[_turnIdJson] != draft.turnId) {
      await _deleteFields();

      return draft;
    }

    try {
      final sent = draft.sentChoices;

      return AnswersDraft(
        turnId: draft.turnId,
        choices: _merge(draft.choices, json[_choicesJson]),
        idempotencyKey: draft.idempotencyKey,
        sentChoices: sent == null ? null : _merge(sent, json[_sentJson]),
      );
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Поля черновика ответов не разобраны — стираем',
      );
      await _deleteFields();

      return draft;
    }
  }

  Future<void> _writeFields(AnswersDraft draft) async {
    final choices = _fieldsOf(draft.choices);
    final sentChoices = draft.sentChoices;
    final sent = sentChoices == null ? null : _fieldsOf(sentChoices);

    try {
      if (choices.isEmpty && (sent == null || sent.isEmpty)) {
        return await _secureStorage.deleteValue(_fieldsKey);
      }

      await _secureStorage.setValue(
        _fieldsKey,
        jsonEncode({
          _turnIdJson: draft.turnId,
          _choicesJson: choices,
          _sentJson: ?sent,
        }),
      );
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Поля черновика ответов не записаны',
      );
    }
  }

  /// Выбор черновика с полями из [json] — `{question_id: {key: text}}`.
  /// Поля без выбора по вопросу не поднимаются: выбор главный.
  static Map<String, AnswerChoice> _merge(
    Map<String, AnswerChoice> choices,
    Object? json,
  ) {
    if (json is! Map<String, dynamic>) return choices;

    return {
      for (final MapEntry(key: id, value: choice) in choices.entries)
        id: switch (json[id]) {
          final Map<String, dynamic> fields => choice.withFieldValues(
            fields.map((key, value) => MapEntry(key, value as String)),
          ),
          _ => choice,
        },
    };
  }

  static Map<String, Map<String, String>> _fieldsOf(
    Map<String, AnswerChoice> choices,
  ) => {
    for (final MapEntry(key: id, value: choice) in choices.entries)
      if (choice.fieldValues.isNotEmpty) id: choice.fieldValues,
  };

  Future<void> _remove() async {
    try {
      await _localStorage.remove(_key);
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик ответов не стёрт');
    }
    await _deleteFields();
  }

  Future<void> _deleteFields() async {
    try {
      await _secureStorage.deleteValue(_fieldsKey);
    } on Object catch (error, stackTrace) {
      _logger.error(
        error.runtimeType,
        stackTrace,
        message: 'Поля черновика ответов не стёрты',
      );
    }
  }

  /// Выполнить [operation], когда закончатся все начатые раньше записи.
  static Future<T> _exclusive<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then(
      (_) => Future<void>.value(),
      onError: (Object _) => Future<void>.value(),
    );

    return result;
  }
}
