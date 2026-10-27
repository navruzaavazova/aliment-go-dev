import 'package:case_data/case_data.dart';
import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'rename_case_command.dart';
part 'rename_case_event.dart';
part 'rename_case_state.dart';

/// Шит «Название дела» (SPEC AG-0031 §2).
///
/// - «Сохранить» неактивна, пока текст не изменился, и в загрузке на время
///   запроса; пустое — название снова из плана.
/// - «Вернуть название из плана» — сразу запрос с `null`.
/// - Сеть или `5xx` (Д-109) — шит остаётся, текст на месте, тост «Повторить».
/// - `409 case_archived` (Д-112) — тост и закрыть: дело завершили.
class RenameCaseBloc extends BaseBloc<RenameCaseEvent, RenameCaseState>
    with UiCommands<RenameCaseCommand> {
  RenameCaseBloc({
    required this._caseId,
    required this._rename,
    required String title,
    required bool hasCustomTitle,
  }) : super(
         RenameCaseState(
           initial: title,
           text: title,
           hasCustomTitle: hasCustomTitle,
         ),
       ) {
    on<RenameCaseTextChanged>(
      (event, emit) => emit(state.copyWith(text: event.text)),
    );
    on<RenameCaseSaved>((_, emit) => _save(emit, state.text));
    on<RenameCaseRestored>((_, emit) => _save(emit, null));
  }

  final String _caseId;
  final RenameCaseUseCase _rename;

  Future<void> _save(Emitter<RenameCaseState> emit, String? title) async {
    if (state.isSaving) return;

    emit(state.copyWith(isSaving: true));
    final result = await _rename(
      RenameCaseParams(caseId: _caseId, title: title),
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (renamed) => addUiCommand(RenameCaseDoneCommand(renamed)),
      onFailure: (failure) {
        emit(state.copyWith(isSaving: false));
        switch (failure) {
          case CaseArchivedFailure():
            addUiCommand(const RenameCaseArchivedCommand());
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          case UnauthorizedFailure() || RequestCancelledFailure():
            break;
          default:
            addUiCommand(
              RenameCaseFailedCommand(
                retry: title == null
                    ? const RenameCaseRestored()
                    : const RenameCaseSaved(),
              ),
            );
        }
      },
    );
  }
}
