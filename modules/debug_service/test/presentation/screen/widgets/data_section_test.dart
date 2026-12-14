import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/data/logging/app_talker.dart';
import 'package:debug_service/data/network/noop_http_inspector.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_view.dart';
import 'package:debug_service/presentation/screen/widgets/data_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDebugBloc extends MockBloc<DebugEvent, DebugState>
    implements DebugBloc {}

void main() {
  setUpAll(
    () => registerFallbackValue(const MocksToggledEvent(isEnabled: true)),
  );

  Future<_MockDebugBloc> pumpView(
    WidgetTester tester, {
    required Flavor flavor,
  }) async {
    final bloc = _MockDebugBloc();

    whenListen(
      bloc,
      const Stream<DebugState>.empty(),
      initialState: DebugState(
        saved: const DebugConfig(),
        draft: const DebugConfig(),
        presets: const ServerPresets(
          dev: 'https://dev.api.alimentgo.example',
          prod: 'https://api.alimentgo.example',
        ),
        flavor: flavor,
      ),
    );
    addTearDown(bloc.close);

    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<DebugBloc>.value(
          value: bloc,
          child: DebugView(
            talker: createAppTalker(isDebugAvailable: true),
            httpInspector: const NoopHttpInspector(),
          ),
        ),
      ),
    );

    return bloc;
  }

  group('Переключатель встроенных моков', () {
    testWidgets('в dev виден и по умолчанию включён', (tester) async {
      await pumpView(tester, flavor: Flavor.dev);

      expect(find.byType(DataSection), findsOneWidget);
      expect(
        tester.widget<Switch>(find.byKey(DataSection.mocksSwitchKey)).value,
        isTrue,
      );
    });

    testWidgets('в prod его нет: моков там не бывает', (tester) async {
      await pumpView(tester, flavor: Flavor.prod);

      expect(find.byType(DataSection), findsNothing);
    });

    testWidgets('тап выключает моки в черновике', (tester) async {
      final bloc = await pumpView(tester, flavor: Flavor.dev);

      await tester.tap(find.byKey(DataSection.mocksSwitchKey));

      verify(() => bloc.add(const MocksToggledEvent(isEnabled: false)))
          .called(1);
    });
  });

  group('Переключатель демо-дел спецблоков (AG-0059)', () {
    testWidgets('в dev виден и по умолчанию включён', (tester) async {
      await pumpView(tester, flavor: Flavor.dev);

      expect(
        tester.widget<Switch>(find.byKey(DataSection.demoCasesSwitchKey)).value,
        isTrue,
      );
      expect(find.textContaining('видны'), findsOneWidget);
    });

    testWidgets('в prod его нет: демо-дела есть только в Mockoon', (
      tester,
    ) async {
      await pumpView(tester, flavor: Flavor.prod);

      expect(find.byKey(DataSection.demoCasesSwitchKey), findsNothing);
    });

    testWidgets('тап скрывает демо-дела в черновике', (tester) async {
      final bloc = await pumpView(tester, flavor: Flavor.dev);

      await tester.tap(find.byKey(DataSection.demoCasesSwitchKey));

      verify(() => bloc.add(const DemoCasesToggledEvent(isShown: false)))
          .called(1);
    });
  });
}
