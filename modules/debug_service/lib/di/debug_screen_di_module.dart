import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/domain/services/app_restarter.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';

/// Скоуп дебаг-экрана: живёт, пока открыт экран.
class DebugScreenDiModule extends BaseDiModule {
  const DebugScreenDiModule();

  @override
  void initModule(GetIt getIt) =>
      ///
      /// Presentation
      getIt.registerFactory<DebugBloc>(
        () => DebugBloc(
          storage: getIt<DebugConfigStorage>(),
          restarter: getIt<AppRestarter>(),
          presets: getIt<ServerPresets>(),
          flavor: FlavorConfig.current,
          urlLauncher: getIt<AppUrlLauncher>(),
        ),
      );
}
