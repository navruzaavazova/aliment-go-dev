import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/data/logging/app_talker.dart';
import 'package:debug_service/data/network/noop_http_inspector.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_menu_entry.dart';
import 'package:debug_service/presentation/screen/debug_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockDebugBloc extends MockBloc<DebugEvent, DebugState>
    implements DebugBloc {}

void main() {
  Future<void> pumpView(
    WidgetTester tester,
    List<DebugMenuEntry> entries,
  ) async {
    final bloc = _MockDebugBloc();
    whenListen(
      bloc,
      const Stream<DebugState>.empty(),
      initialState: const DebugState(
        saved: DebugConfig(),
        draft: DebugConfig(),
        presets: ServerPresets(
          dev: 'https://dev.api.alimentgo.example',
          prod: 'https://api.alimentgo.example',
        ),
        flavor: Flavor.dev,
      ),
    );
    addTearDown(bloc.close);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<DebugBloc>.value(
          value: bloc,
          child: DebugView(
            talker: createAppTalker(isDebugAvailable: true),
            httpInspector: const NoopHttpInspector(),
            entries: entries,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('DebugView.entries', () {
    testWidgets('без пунктов приложения секции нет', (tester) async {
      await pumpView(tester, const <DebugMenuEntry>[]);

      expect(find.text('ИНСТРУМЕНТЫ'), findsNothing);
    });

    testWidgets('пункт приложения показывается и открывает свой экран', (
      tester,
    ) async {
      await pumpView(tester, <DebugMenuEntry>[
        DebugMenuEntry(
          title: 'Галерея UI Kit',
          icon: Icons.grid_view,
          builder: (_) => const Scaffold(body: Text('экран галереи')),
        ),
      ]);

      expect(find.text('ИНСТРУМЕНТЫ'), findsOneWidget);

      await tester.tap(find.text('Галерея UI Kit'));
      await tester.pumpAndSettle();

      expect(find.text('экран галереи'), findsOneWidget);
    });
  });
}
