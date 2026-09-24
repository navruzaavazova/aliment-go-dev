import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/cancel_turn_use_case.dart';
import 'package:turn/domain/usecases/restart_turn_use_case.dart';
import 'package:turn/domain/usecases/watch_turn_use_case.dart';
import 'package:turn/presentation/bloc/turn_bloc.dart';

/// DI ожидания (S6). Скоуп — экрана: открывает `TurnScreen`.
///
/// Своих данных у модуля нет: ход живёт в `case_data` (D46). Из корневого
/// скоупа берутся `TurnRepository` (`CaseDiModule`) и `UuidGenerator`.
class TurnDiModule extends BaseDiModule {
  const TurnDiModule();

  @override
  void initModule(GetIt getIt) {
    getIt
      ///
      /// Domain
      ..registerFactory(
        () => WatchTurnUseCase(repository: getIt<TurnRepository>()),
      )
      ..registerFactory(
        () => CancelTurnUseCase(repository: getIt<TurnRepository>()),
      )
      ..registerFactory(
        () => RestartTurnUseCase(
          repository: getIt<TurnRepository>(),
          uuid: getIt<UuidGenerator>(),
        ),
      )
      ///
      /// Presentation
      ..registerFactoryParam<TurnBloc, TurnTarget, void>(
        (target, _) => TurnBloc(
          target: target,
          watchTurn: getIt<WatchTurnUseCase>(),
          cancelTurn: getIt<CancelTurnUseCase>(),
          restartTurn: getIt<RestartTurnUseCase>(),
        ),
      );
  }
}
