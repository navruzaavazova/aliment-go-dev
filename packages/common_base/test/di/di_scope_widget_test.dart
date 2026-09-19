import 'package:common_base/di.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Module extends BaseDiModule {
  _Module();

  @override
  void initModule(GetIt getIt) => getIt.registerFactory<String>(() => 'hello');
}

void main() {
  setUp(() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
  });

  testWidgets('pushScope на mount, popScope на unmount', (tester) async {
    final module = _Module();
    var initializedCalls = 0;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DiScopeWidget<_Module>(
          module: module,
          onModuleInitialized: (_) => initializedCalls++,
          builder: (context, module) => Text(module.get<String>()),
        ),
      ),
    );

    expect(find.text('hello'), findsOneWidget);
    expect(initializedCalls, 1);
    expect(module.isRegistered<String>(), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    expect(module.isRegistered<String>(), isFalse);
  });

  testWidgets('вариант с child', (tester) async {
    final module = _Module();

    await tester.pumpWidget(
      DiScopeWidget<_Module>(module: module, child: const SizedBox.shrink()),
    );

    expect(module.isRegistered<String>(), isTrue);
  });
}
