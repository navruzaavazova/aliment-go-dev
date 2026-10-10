import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:equatable/equatable.dart';

part 'region_picker_event.dart';
part 'region_picker_state.dart';

/// Выбор региона S4.4 (AG-0024): поиск по статическому списку субъектов
/// `RuRegions` — без юзкейса и данных, список в ядре.
class RegionPickerBloc extends BaseBloc<RegionPickerEvent, RegionPickerState> {
  RegionPickerBloc() : super(const RegionPickerState()) {
    on<RegionPickerQueryChangedEvent>(_onQueryChanged);
  }

  /// Поиск по мере ввода: 89 строк, пересчёт синхронный, без задержки.
  void _onQueryChanged(
    RegionPickerQueryChangedEvent event,
    Emitter<RegionPickerState> emit,
  ) => emit(
    RegionPickerState(
      query: event.query,
      visible: RuRegions.search(event.query),
    ),
  );
}
