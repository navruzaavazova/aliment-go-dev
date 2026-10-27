import 'package:app_update/app_update.dart';
import 'package:app_update/presentation/upgrade_required_screen.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/fakes.dart';

const _links = StoreLinks(
  appStore: 'https://apps.apple.com/app/id1',
  googlePlay: 'https://play.google.com/store/apps/details?id=x',
);

void main() {
  late FakeUpgradeRequirement requirement;
  late MockAppUrlLauncher launcher;
  late RootBackButtonDispatcher backButton;
  late int navigatorBacks;

  setUp(() {
    requirement = FakeUpgradeRequirement();
    launcher = MockAppUrlLauncher();
    navigatorBacks = 0;
    // Навигатор приложения слушает тот же корневой диспетчер.
    backButton = RootBackButtonDispatcher()
      ..addCallback(() {
        navigatorBacks++;

        return SynchronousFuture<bool>(true);
      });
    when(() => launcher.open(any())).thenAnswer((_) async => true);
  });

  /// Как в приложении: блок — в `builder`, над навигатором.
  Future<void> pumpGate(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AlgTheme.light().copyWith(platform: platform),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 58, bottom: 34),
            viewPadding: const EdgeInsets.only(top: 58, bottom: 34),
            disableAnimations: true,
          ),
          child: UpgradeGate(
            requirement: requirement,
            links: _links,
            urlLauncher: launcher,
            backButtonDispatcher: backButton,
            child: navigator ?? const SizedBox.shrink(),
          ),
        ),
        home: const Scaffold(body: Center(child: Text('экран под блоком'))),
      ),
    );
    await tester.pump();
  }

  testWidgets('версию приняли — блока нет, экран как есть', (tester) async {
    await pumpGate(tester);

    expect(find.byType(UpgradeRequiredScreen), findsNothing);
    expect(find.text('экран под блоком'), findsOneWidget);
  });

  testWidgets('426 с прошлого запуска — блок сразу, тексты SPEC §6', (
    tester,
  ) async {
    requirement.isRequired = true;
    await pumpGate(tester);

    expect(find.byType(UpgradeRequiredScreen), findsOneWidget);
    expect(find.text('Обновите приложение'), findsOneWidget);
    expect(
      find.text(
        'В этой версии дела не загрузятся — мы изменили, как приложение '
        'получает данные. Всё, что вы сохранили, на месте.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(AlgIcons.systemUpdate), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/update.png'),
    );
  });

  testWidgets('426 по ходу — блок встаёт, принятая версия — уходит', (
    tester,
  ) async {
    await pumpGate(tester);

    requirement.raise();
    await tester.pump();
    expect(find.byType(UpgradeRequiredScreen), findsOneWidget);

    requirement.accept();
    await tester.pump();
    expect(find.byType(UpgradeRequiredScreen), findsNothing);
  });

  testWidgets('экран под блоком не озвучивается', (tester) async {
    final semantics = tester.ensureSemantics();
    requirement.isRequired = true;
    await pumpGate(tester);

    expect(find.bySemanticsLabel('экран под блоком'), findsNothing);
    semantics.dispose();
  });

  testWidgets('«назад» под блоком до навигатора не доходит', (tester) async {
    await pumpGate(tester);

    requirement.raise();
    await tester.pump();
    final swallowed = await backButton.invokeCallback(
      SynchronousFuture<bool>(false),
    );

    expect(swallowed, isTrue);
    expect(navigatorBacks, 0);

    requirement.accept();
    await tester.pump();
    await backButton.invokeCallback(SynchronousFuture<bool>(false));

    expect(navigatorBacks, 1);
  });

  testWidgets('426 с прошлого запуска — «назад» перехвачен с первого кадра', (
    tester,
  ) async {
    requirement.isRequired = true;
    await pumpGate(tester);

    await backButton.invokeCallback(SynchronousFuture<bool>(false));

    expect(navigatorBacks, 0);
  });

  testWidgets('Android — «Обновить в Google Play» и его страница', (
    tester,
  ) async {
    requirement.isRequired = true;
    await pumpGate(tester);

    await tester.tap(find.text('Обновить в Google Play'));

    verify(() => launcher.open(_links.googlePlay)).called(1);
  });

  testWidgets('iOS — «Обновить в App Store» и его страница', (tester) async {
    requirement.isRequired = true;
    await pumpGate(tester, platform: TargetPlatform.iOS);

    await tester.tap(find.text('Обновить в App Store'));

    verify(() => launcher.open(_links.appStore)).called(1);
  });
}
