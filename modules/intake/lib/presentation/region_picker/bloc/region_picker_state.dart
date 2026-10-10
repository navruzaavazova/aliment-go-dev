part of 'region_picker_bloc.dart';

class RegionPickerState extends Equatable {
  const RegionPickerState({this.query = '', this.visible = RuRegions.all});

  /// Текст поиска как введён.
  final String query;

  /// Регионы под [query]; без запроса — все.
  final List<RuRegion> visible;

  @override
  List<Object?> get props => [query, visible];
}
