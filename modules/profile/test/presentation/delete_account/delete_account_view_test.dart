import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profile/domain/failures/account_failure.dart';
import 'package:profile/presentation/delete_account/bloc/delete_account_bloc.dart';
import 'package:profile/presentation/delete_account/delete_account_view.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/fake_routers.dart';
import '../../support/profile_mocks.dart';
import '../../support/pump_profile.dart';

void main() {
  late MockDeleteAccount delete;
  late FakeDeleteAccountRouter router;

  setUp(() {
    delete = MockDeleteAccount();
    router = FakeDeleteAccountRouter();
  });

  Future<void> pump(WidgetTester tester) => pumpProfile(
    tester,
    BlocProvider<DeleteAccountBloc>(
      create: (_) => DeleteAccountBloc(email: 'a@mail.ru', delete: delete),
      child: DeleteAccountView(router: router),
    ),
  );

  AppButton submit(WidgetTester tester) => tester.widget<AppButton>(
    find.widgetWithText(AppButton, 'Удалить навсегда'),
  );

  testWidgets('шапка с крестиком, тексты SPEC, кнопка выключена пустым', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Удаление аккаунта'), findsOneWidget);
    expect(find.text('шаг 2 из 2'), findsOneWidget);
    expect(find.byIcon(AlgIcons.close), findsOneWidget);
    expect(find.text('Введите пароль'), findsOneWidget);
    expect(
      find.text('Это последний шаг. После него аккаунт и все дела удалятся.'),
      findsOneWidget,
    );
    expect(submit(tester).isEnabled, isFalse);
  });

  testWidgets('неверный пароль — ошибка под полем, текст на месте', (
    tester,
  ) async {
    when(() => delete(any())).thenAnswer(
      (_) async =>
          const Result<AppFailure, void>.failure(InvalidPasswordFailure()),
    );
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'Пароль2026');
    await tester.pump();
    expect(submit(tester).isEnabled, isTrue);

    await tester.tap(find.text('Удалить навсегда'));
    await tester.pumpAndSettle();

    expect(find.text('Неверный пароль'), findsOneWidget);
    expect(find.text('Пароль2026'), findsOneWidget);
  });

  testWidgets('429 — текст с минутами под полем', (tester) async {
    when(() => delete(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        AccountRateLimitedFailure(retryAfter: Duration(seconds: 840)),
      ),
    );
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'p');
    await tester.pump();
    await tester.tap(find.text('Удалить навсегда'));
    await tester.pumpAndSettle();

    expect(
      find.text('Слишком много попыток. Повторите через 14 минут'),
      findsOneWidget,
    );
  });

  testWidgets('204 — в роутер на гостевой S2', (tester) async {
    when(() => delete(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'p');
    await tester.pump();
    await tester.tap(find.text('Удалить навсегда'));
    // Кнопка крутит спиннер, пока роутер не сменит экран: `pumpAndSettle`
    // не дождался бы конца.
    await tester.pump();
    await tester.pump();

    expect(router.calls, <String>['deleted']);
  });

  testWidgets('крестик и «Забыли пароль?» — в роутер', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Забыли пароль?'));
    await tester.tap(find.byIcon(AlgIcons.close));
    await tester.pump();

    expect(router.calls, <String>['reset:a@mail.ru', 'close']);
  });

  testWidgets('5xx — тост с «Повторить», повтор отправляет снова', (
    tester,
  ) async {
    when(() => delete(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        NetworkInfraFailure(statusCode: 500),
      ),
    );
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'p');
    await tester.pump();
    await tester.tap(find.text('Удалить навсегда'));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось удалить аккаунт'), findsOneWidget);

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    verify(() => delete('p')).called(2);
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });
}
