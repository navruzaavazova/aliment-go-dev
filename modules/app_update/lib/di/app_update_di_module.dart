import 'package:app_update/data/service/upgrade_requirement_impl.dart';
import 'package:app_update/domain/services/upgrade_requirement.dart';
import 'package:common_base/di.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// DI модуля обновления. Своего скоупа нет: блок живёт над всем
/// приложением, вердикт — на весь процесс.
///
/// [UpgradeRequiredSignal] регистрирует корень приложения вместе
/// с интерцептором версии контракта.
class AppUpdateDiModule extends BaseDiModule {
  const AppUpdateDiModule({required this.contractVersion});

  /// Версия контракта, с которой собрано приложение.
  final String contractVersion;

  @override
  void initModule(GetIt getIt) {
    getIt
      // Подписку на сигнал включает composition root (`attach`),
      // снимает сброс DI.
      ..registerLazySingleton<UpgradeRequirementImpl>(
        () => UpgradeRequirementImpl(
          signal: getIt<UpgradeRequiredSignal>(),
          storage: getIt<LocalStorage>(),
          contractVersion: contractVersion,
          logger: getIt<Logger>(),
        ),
        dispose: (requirement) => requirement.detach(),
      )
      ..registerLazySingleton<UpgradeRequirement>(
        () => getIt<UpgradeRequirementImpl>(),
      );
  }
}
