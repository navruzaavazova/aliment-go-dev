part of 'region_picker_bloc.dart';

sealed class RegionPickerEvent extends BaseEvent {
  const RegionPickerEvent();
}

/// Текст поиска изменился, в том числе очищен крестиком или «Сбросить
/// поиск».
final class RegionPickerQueryChangedEvent extends RegionPickerEvent {
  const RegionPickerQueryChangedEvent(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}
