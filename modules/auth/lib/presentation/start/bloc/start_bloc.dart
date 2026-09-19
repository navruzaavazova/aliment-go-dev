import 'package:auth/domain/entities/start_target.dart';
import 'package:auth/domain/usecases/resolve_start_target_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'start_command.dart';
part 'start_event.dart';
part 'start_state.dart';

/// Старт: решает, куда вести (SPEC §2), и отдаёт это командой — своего
/// экрана у старта нет.
///
/// Не решилось (сбой, которого сценарий не знает) — S0: показать дисклеймер
/// лишний раз безопасно, пропустить — нет.
class StartBloc extends BaseBloc<StartEvent, StartState>
    with UiCommands<StartCommand> {
  StartBloc({required this._resolveStartTarget}) : super(const StartState()) {
    on<StartEvent>(_onEvent);
  }

  final ResolveStartTargetUseCase _resolveStartTarget;

  Future<void> _onEvent(StartEvent event, Emitter<StartState> emit) async {
    switch (event) {
      case StartRequestedEvent():
        await _onStartRequested();
    }
  }

  Future<void> _onStartRequested() async {
    final result = await _resolveStartTarget(const EmptyUseCaseParams());
    if (isClosed) return;

    final target = result.fold(
      onFailure: (_) => StartTarget.disclaimer,
      onSuccess: (target) => target,
    );
    addUiCommand(StartResolvedCommand(target));
  }
}
