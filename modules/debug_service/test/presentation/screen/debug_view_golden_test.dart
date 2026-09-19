import 'package:bloc_test/bloc_test.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/data/logging/app_talker.dart';
import 'package:debug_service/data/network/noop_http_inspector.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/presentation/screen/bloc/debug_bloc.dart';
import 'package:debug_service/presentation/screen/debug_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockDebugBloc extends MockBloc<DebugEvent, DebugState>
    implements DebugBloc {}

void main() {
  const presets = ServerPresets(
    dev: 'https://dev.api.alimentgo.example',
    prod: 'https://api.alimentgo.example',
  );

  DebugState stateOf({
    DebugConfig saved = const DebugConfig(),
    DebugConfig? draft,
  }) => DebugState(
    saved: saved,
    draft: draft ?? saved,
    presets: presets,
    flavor: Flavor.dev,
  );

  Future<void> pumpView(WidgetTester tester, DebugState state) async {
    final bloc = _MockDebugBloc();
    whenListen(bloc, const Stream<DebugState>.empty(), initialState: state);
    addTearDown(bloc.close);

    tester.view
      ..physicalSize = const Size(1170, 2100)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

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
    await tester.pump();
  }

  group('DebugView golden', () {
    testWidgets('дефолт: ничего не выбрано, применять нечего', (tester) async {
      await pumpView(tester, stateOf());

      await expectLater(
        find.byType(DebugView),
        matchesGoldenFile('goldens/debug_view_default.png'),
      );
    });

    testWidgets('невалидный custom URL', (tester) async {
      await pumpView(
        tester,
        stateOf(
          draft: const DebugConfig(
            serverKind: ServerKind.custom,
            customBaseUrl: '10.0.2.2:8000',
          ),
        ),
      );

      await expectLater(
        find.byType(DebugView),
        matchesGoldenFile('goldens/debug_view_invalid_url.png'),
      );
    });

    testWidgets('прокси включён — кнопка активна', (tester) async {
      await pumpView(
        tester,
        stateOf(draft: const DebugConfig(isProxyEnabled: true)),
      );

      await expectLater(
        find.byType(DebugView),
        matchesGoldenFile('goldens/debug_view_proxy_enabled.png'),
      );
    });
  });
}
