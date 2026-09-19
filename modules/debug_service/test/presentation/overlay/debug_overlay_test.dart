import 'package:debug_service/presentation/overlay/debug_button.dart';
import 'package:debug_service/presentation/overlay/debug_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Кнопка растянута на весь экран (Positioned.fill), кликабельна только
  // сама «пилюля» — жесты шлём в неё.
  final debugButton = find.byIcon(Icons.bug_report);

  group('DebugOverlay', () {
    testWidgets('кнопка висит поверх приложения', (tester) async {
      await tester.pumpWidget(const _Harness());

      expect(find.text('Alimentgo'), findsOneWidget);
      expect(find.byType(DebugButton), findsOneWidget);
      expect(debugButton, findsOneWidget);
    });

    testWidgets('long-press скрывает кнопку до перезапуска', (tester) async {
      await tester.pumpWidget(const _Harness());

      await tester.longPress(debugButton);
      await tester.pump();

      expect(debugButton, findsNothing);
      // Приложение под оверлеем продолжает работать.
      expect(find.text('Alimentgo'), findsOneWidget);
    });

    testWidgets('кнопка перетаскивается и не уезжает за край', (tester) async {
      await tester.pumpWidget(const _Harness());
      final before = tester.getTopLeft(debugButton);

      // Тащим далеко влево-вверх, за пределы экрана.
      await tester.drag(debugButton, const Offset(-2000, -2000));
      await tester.pump();

      final after = tester.getTopLeft(debugButton);
      expect(after.dx, lessThan(before.dx));
      expect(after.dx, greaterThanOrEqualTo(0));
      expect(after.dy, greaterThanOrEqualTo(0));
    });

    testWidgets('оверлей не съедает нажатия приложения', (tester) async {
      var appTaps = 0;
      await tester.pumpWidget(_Harness(onAppTap: () => appTaps++));

      await tester.tap(find.text('Alimentgo'));
      await tester.pump();

      expect(appTaps, 1);
    });
  });
}

class _Harness extends StatefulWidget {
  const _Harness({this.onAppTap});

  final VoidCallback? onAppTap;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigatorKey,
    builder: (context, child) =>
        DebugOverlay(navigatorKey: _navigatorKey, child: child),
    home: Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: widget.onAppTap ?? () {},
          child: const Text('Alimentgo'),
        ),
      ),
    ),
  );
}
