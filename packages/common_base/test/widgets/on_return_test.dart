import 'package:common_base/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('экран накрыли — onLeave, сняли верхний — onReturn', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    var returns = 0;
    var leaves = 0;

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: OnReturn(
          onReturn: () => returns++,
          onLeave: () => leaves++,
          child: const SizedBox(),
        ),
      ),
    );

    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const SizedBox()),
    );
    await tester.pumpAndSettle();

    expect(leaves, greaterThan(0));
    expect(returns, 0);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    expect(returns, 1);
  });
}
