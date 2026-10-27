import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';

/// Черновик S5 удалённого дела (AG-0031): текст ситуации — ПДн,
/// держать его без дела незачем.
///
/// Собирается в корне приложения из его хранилищ, как
/// `SituationLocalReset`.
class SituationCaseLocalData implements CaseLocalData {
  SituationCaseLocalData({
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
  Future<void> forget(String caseId) => _drafts.remove(caseId);
}
