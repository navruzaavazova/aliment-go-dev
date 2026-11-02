import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/domain/entities/account.dart';
import 'package:profile/domain/entities/profile_data.dart';
import 'package:profile/presentation/profile/bloc/profile_bloc.dart';
import 'package:profile/presentation/profile/profile_view.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/fake_routers.dart';
import '../../support/profile_mocks.dart';
import '../../support/pump_profile.dart';

void main() {
  late MockReadSession readSession;
  late MockLoadAccount loadAccount;
  late MockPrepareLogout prepareLogout;
  late MockLogout logout;
  late MockAppInfoService appInfo;
  late FakeProfileRouter router;

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() {
    readSession = MockReadSession();
    loadAccount = MockLoadAccount();
    prepareLogout = MockPrepareLogout();
    logout = MockLogout();
    appInfo = MockAppInfoService();
    router = FakeProfileRouter();
    when(appInfo.read)
        .thenAnswer((_) async => const AppInfo(version: '1.0.0', build: '42'));
    when(() => readSession(any())).thenAnswer(
      (_) async => const Result<AppFailure, ProfileData>.success(
        AccountProfile(email: 'm.ivanova@mail.ru'),
      ),
    );
    when(() => loadAccount(any()))
        .thenAnswer((_) async => Result.success(testAccount));
  });

  Future<void> pump(WidgetTester tester, {double textScale = 1}) => pumpProfile(
    tester,
    BlocProvider<ProfileBloc>(
      create: (_) => ProfileBloc(
        readSession: readSession,
        loadAccount: loadAccount,
        prepareLogout: prepareLogout,
        logout: logout,
        appInfo: appInfo,
      )..add(const ProfileRequested()),
      child: ProfileView(router: router),
    ),
    textScale: textScale,
  );

  testWidgets('S11: почта, «Аккаунт с … · N дел», группы и версия', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Профиль'), findsOneWidget);
    expect(find.text('m.ivanova@mail.ru'), findsOneWidget);
    expect(find.text('Аккаунт с 18 сентября 2026 · 2 дела'), findsOneWidget);
    expect(find.text('О ПРИЛОЖЕНИИ'), findsOneWidget);
    expect(find.text('Политика конфиденциальности'), findsOneWidget);
    expect(find.text('1.0.0 (42)'), findsOneWidget);
    expect(find.text('АККАУНТ'), findsOneWidget);
    expect(find.text('Выйти'), findsOneWidget);
    expect(find.text('Удалить аккаунт и данные'), findsOneWidget);
    // Группы ПОМОЩЬ нет — экран юриста отдельной задачей.
    expect(find.text('Связаться с юристом'), findsNothing);
  });

  testWidgets('дел в работе нет — без «· N дел»', (tester) async {
    when(() => loadAccount(any())).thenAnswer(
      (_) async => Result.success(
        Account(
          email: testAccount.email,
          createdAt: testAccount.createdAt,
          counts: const AccountCounts(
            casesActive: 0,
            casesTotal: 1,
            documents: 0,
            submissions: 0,
          ),
        ),
      ),
    );
    await pump(tester);

    expect(find.text('Аккаунт с 18 сентября 2026'), findsOneWidget);
  });

  testWidgets('без сети — почта из сессии без подписи', (tester) async {
    when(() => loadAccount(any()))
        .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
    await pump(tester);

    expect(find.text('m.ivanova@mail.ru'), findsOneWidget);
    expect(find.textContaining('Аккаунт с'), findsNothing);
    expect(find.text('Выйти'), findsOneWidget);
  });

  testWidgets(
    'почта не прочиталась и без сети — без карточки, выход без почты',
    (tester) async {
      when(() => readSession(any())).thenAnswer(
        (_) async =>
            const Result<AppFailure, ProfileData>.success(AccountProfile()),
      );
      when(() => loadAccount(any()))
          .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
      when(() => prepareLogout(any())).thenAnswer(
        (_) async => const Result<AppFailure, IntakeProgress?>.success(null),
      );
      await pump(tester);

      expect(find.byType(AccountCard), findsNothing);
      expect(find.text('Выйти'), findsOneWidget);

      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();

      expect(
        find.text('Дела, план и документы останутся в аккаунте.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('S11-guest: текст, две кнопки, нет выхода и удаления', (
    tester,
  ) async {
    when(() => readSession(any())).thenAnswer(
      (_) async =>
          const Result<AppFailure, ProfileData>.success(GuestProfile()),
    );
    await pump(tester);

    expect(find.text('Вы вошли как гость'), findsOneWidget);
    expect(find.text('Дело хранится только на этом телефоне'), findsOneWidget);
    expect(find.textContaining('Анкета перенесётся'), findsOneWidget);
    expect(find.text('Выйти'), findsNothing);
    expect(find.text('Удалить аккаунт и данные'), findsNothing);

    await tester.tap(find.text('Создать аккаунт'));
    await tester.tap(find.text('Войти в аккаунт'));
    await tester.pump();

    expect(router.calls, <String>['register', 'login']);
  });

  testWidgets('политика и «назад» — в роутер', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Политика конфиденциальности'));
    await tester.tap(find.byType(IconCircleButton));
    await tester.pump();

    expect(router.calls, <String>['policy', 'back']);
  });

  testWidgets('выход с анкетой без дела — плашка и «Выйти и удалить»', (
    tester,
  ) async {
    when(() => prepareLogout(any())).thenAnswer(
      (_) async => const Result<AppFailure, IntakeProgress?>.success(
        IntakeProgress(step: 3, total: 7),
      ),
    );
    when(() => logout(any())).thenAnswer(
      (_) async =>
          const Result<AppFailure, String?>.success('m.ivanova@mail.ru'),
    );
    await pump(tester);

    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();

    expect(find.text('Выйти из аккаунта?'), findsOneWidget);
    expect(find.text('Новое дело · анкета, 3 из 7 шагов'), findsOneWidget);

    await tester.tap(find.text('Выйти и удалить анкету'));
    await tester.pumpAndSettle();

    expect(router.calls, <String>['logout:m.ivanova@mail.ru']);
  });

  testWidgets('шаг 1 удаления — строки по числам, данные о людях всегда', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Удалить аккаунт и данные'));
    await tester.pumpAndSettle();

    expect(find.text('Удалить аккаунт?'), findsOneWidget);
    expect(find.text('3 дела и их планы'), findsOneWidget);
    expect(find.text('23 документа'), findsOneWidget);
    expect(find.text('9 подач и их сроки'), findsOneWidget);
    expect(find.text('Данные о вас, должниках и детях'), findsOneWidget);
    expect(find.text('Скачанные .docx на телефоне останутся.'), findsOneWidget);

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();

    expect(router.calls, <String>['delete:m.ivanova@mail.ru']);
  });

  testWidgets('360 × 640, крупный шрифт — без overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    await pump(tester, textScale: 1.3);

    expect(tester.takeException(), isNull);
  });
}
