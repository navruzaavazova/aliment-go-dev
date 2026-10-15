import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';

/// Черновик ответов S7 стирается вместе с сессией: ответы — часть дела,
/// следующему человеку на этом устройстве их видеть незачем, а поля
/// работодателя — ПДн (D66, CLAUDE.md, запрет 2).
///
/// Кэш банка вопросов остаётся: в нём нет ничего о человеке, и он годится
/// любому аккаунту.
///
/// Собирается в корне приложения из его хранилищ. Образец —
/// `SituationLocalReset`.
class TurnLocalReset implements LocalDataReset {
  TurnLocalReset({
    required LocalStorage localStorage,
    required SecureStorage secureStorage,
    required Logger logger,
  }) : _drafts = AnswersDraftRepositoryImpl(
         localStorage: localStorage,
         secureStorage: secureStorage,
         logger: logger,
       );

  final AnswersDraftRepositoryImpl _drafts;

  @override
  Future<void> clear() => _drafts.clear();
}
