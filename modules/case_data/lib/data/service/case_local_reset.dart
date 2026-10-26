import 'package:case_data/data/service/case_visit_service_impl.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';

/// Отметки «последнее открытое» и пометки «перенесено из гостя» (D69)
/// стираются вместе с сессией: следующему
/// человеку на устройстве чужие дела ни к чему (D68).
///
/// Собирается в корне приложения из его хранилищ. Образец — `IntakeLocalReset`.
class CaseLocalReset implements LocalDataReset {
  CaseLocalReset({required LocalStorage localStorage, required Logger logger})
    : _visits = CaseVisitServiceImpl(
        localStorage: localStorage,
        clock: const SystemAppClock(),
        logger: logger,
      );

  final CaseVisitServiceImpl _visits;

  @override
  Future<void> clear() => _visits.clear();
}
