import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';

/// Черновики S5 стираются вместе с сессией: текст ситуации — ПДн,
/// и следующему человеку на этом устройстве его видеть нельзя
/// (CLAUDE.md, запрет 2; D45).
///
/// Собирается в корне приложения из его хранилищ — у модуля в этот момент
/// своего скоупа нет. Образец — `IntakeLocalReset`.
class SituationLocalReset implements LocalDataReset {
  SituationLocalReset({
    required SecureStorage secureStorage,
    required LocalStorage localStorage,
    required UuidGenerator uuid,
    required Logger logger,
  }) : _drafts = SituationDraftRepositoryImpl(
         secureStorage: secureStorage,
         localStorage: localStorage,
         uuid: uuid,
         logger: logger,
       );

  final SituationDraftRepositoryImpl _drafts;

  @override
  Future<void> clear() => _drafts.clear();
}
