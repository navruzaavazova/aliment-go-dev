import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';

/// Черновик анкеты стирается вместе с сессией: в нём ФИО, адреса и дети,
/// и следующему человеку на этом устройстве их видеть нельзя
/// (CLAUDE.md, запрет 2).
///
/// Собирается в корне приложения из его хранилищ — у модуля в этот момент
/// своего скоупа нет. Образец — `AuthLocalReset`.
class IntakeLocalReset implements LocalDataReset {
  IntakeLocalReset({
    required SecureStorage secureStorage,
    required LocalStorage localStorage,
    required UuidGenerator uuid,
    required Logger logger,
  }) : _draft = IntakeDraftRepositoryImpl(
         secureStorage: secureStorage,
         localStorage: localStorage,
         uuid: uuid,
         logger: logger,
       );

  final IntakeDraftRepositoryImpl _draft;

  @override
  Future<void> clear() => _draft.clear();
}
