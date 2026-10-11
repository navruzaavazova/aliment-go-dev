import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/presentation/region_picker/bloc/region_picker_bloc.dart';

void main() {
  test('без запроса — все субъекты', () {
    expect(RegionPickerBloc().state.visible, RuRegions.all);
  });

  blocTest<RegionPickerBloc, RegionPickerState>(
    'поиск по названию и по коду, очистка — снова все',
    build: RegionPickerBloc.new,
    act: (bloc) => bloc
      ..add(const RegionPickerQueryChangedEvent('мос'))
      ..add(const RegionPickerQueryChangedEvent('92'))
      ..add(const RegionPickerQueryChangedEvent('')),
    expect: () => <RegionPickerState>[
      RegionPickerState(query: 'мос', visible: RuRegions.search('мос')),
      RegionPickerState(query: '92', visible: RuRegions.search('92')),
      const RegionPickerState(),
    ],
  );
}
