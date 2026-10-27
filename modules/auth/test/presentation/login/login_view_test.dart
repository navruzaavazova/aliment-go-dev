import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/login_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tokens/tokens.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/auth_harness.dart';
import '../../support/fixtures.dart';

void main() {
  late AuthHarness harness;

  setUpAll(
    () => registerFallbackValue(
      LoginParams(email: testEmail, password: testPassword),
    ),
  );

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  const submit = 'Войти';
  const createAccount = 'Создать аккаунт';
  const wrongPassword =
      'Неверный пароль. Проверьте раскладку или восстановите пароль';

  Finder field(String label) => find.widgetWithText(AppTextField, label);

  TextField input(WidgetTester tester, String label) =>
      tester.widget<TextField>(
        find.descendant(of: field(label), matching: find.byType(TextField)),
      );

  AppButton button(WidgetTester tester, String label) =>
      tester.widget<AppButton>(find.widgetWithText(AppButton, label));

  void stubLogin(Result<AppFailure, PreviousSession> result) =>
      when(() => harness.mocks.login(any())).thenAnswer((_) async => result);

  Future<void> fill(
    WidgetTester tester, {
    String email = 'm.ivanova@mail.ru',
  }) async {
    await tester.enterText(field('E-mail'), email);
    await tester.enterText(field('Пароль'), testPassword.value);
    await tester.pump();
  }

  /// Тост уходит сам — таймер не должен пережить тест.
  Future<void> dismissToast(WidgetTester tester) async {
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  }

  group('S1.1', () {
    testWidgets('тексты и поля — из пакета дизайна', (tester) async {
      await harness.pumpLogin(tester);

      expect(find.text('Вход'), findsNWidgets(2));
      expect(find.text('или создайте аккаунт'), findsOneWidget);
      expect(
        find.text(
          'Дела и документы хранятся в вашем аккаунте — на новом телефоне '
          'ничего не потеряется.',
        ),
        findsOneWidget,
      );
      expect(find.text('Забыли пароль?'), findsOneWidget);
      expect(find.text(submit), findsOneWidget);
      expect(find.text(createAccount), findsOneWidget);
    });

    testWidgets('клавиатуры и автозаполнение: почта и пароль', (tester) async {
      await harness.pumpLogin(tester);

      final email = input(tester, 'E-mail');
      final password = input(tester, 'Пароль');

      expect(email.keyboardType, TextInputType.emailAddress);
      expect(email.autofillHints, <String>[AutofillHints.username]);
      expect(email.textCapitalization, TextCapitalization.none);
      expect(email.autocorrect, isFalse);
      expect(password.obscureText, isTrue);
      expect(password.autofillHints, <String>[AutofillHints.password]);
      expect(find.byType(AutofillGroup), findsOneWidget);
    });

    testWidgets('«Войти» активна только при непустых полях', (tester) async {
      await harness.pumpLogin(tester);

      expect(button(tester, submit).isEnabled, isFalse);

      await tester.enterText(field('E-mail'), 'm');
      await tester.pump();
      expect(button(tester, submit).isEnabled, isFalse);

      await tester.enterText(field('Пароль'), 'x');
      await tester.pump();
      expect(button(tester, submit).isEnabled, isTrue);
    });

    testWidgets('кнопки «назад» нет, пока возвращаться некуда', (tester) async {
      await harness.pumpLogin(tester);

      expect(find.byType(IconCircleButton), findsNothing);
    });

    testWidgets('есть куда вернуться — «назад» есть и ведёт назад', (
      tester,
    ) async {
      harness.loginRouter.isBackAvailable = true;
      await harness.pumpLogin(tester);

      await tester.tap(find.byType(IconCircleButton));

      expect(harness.loginRouter.calls, <String>['back']);
    });

    testWidgets('адрес не распознан — ошибка под почтой по нажатию', (
      tester,
    ) async {
      await harness.pumpLogin(tester);
      await fill(tester, email: 'm.ivanova');

      await tester.tap(find.text(submit));
      await tester.pump();

      expect(
        find.text('Проверьте адрес: в нём нет символа @ или домена'),
        findsOneWidget,
      );
      verifyNever(() => harness.mocks.login(any()));
    });

    testWidgets('успех — список дел', (tester) async {
      stubLogin(const Result.success(PreviousSession.none));
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pump();
      await tester.pump();

      expect(harness.loginRouter.calls, <String>['home']);
    });

    testWidgets('после 401: почта подставлена, пароль пуст, тост (D70)', (
      tester,
    ) async {
      await harness.pumpLogin(
        tester,
        initialEmail: 'm.ivanova@mail.ru',
        isSessionExpired: true,
      );
      await tester.pump();

      expect(find.text('m.ivanova@mail.ru'), findsOneWidget);
      expect(input(tester, 'Пароль').controller?.text, isEmpty);
      expect(find.text('Сеанс закончился. Войдите ещё раз'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/login_session_expired.png'),
      );
      await dismissToast(tester);
    });

    testWidgets('после 401: хватает пароля, тот же человек — назад (D70)', (
      tester,
    ) async {
      stubLogin(const Result.success(PreviousSession.resumed));
      await harness.pumpLogin(tester, initialEmail: 'm.ivanova@mail.ru');

      await tester.enterText(field('Пароль'), testPassword.value);
      await tester.pump();
      await tester.tap(find.text(submit));
      await tester.pump();
      await tester.pump();

      verify(
        () => harness.mocks.login(
          LoginParams(email: testEmail, password: testPassword),
        ),
      ).called(1);
      expect(harness.loginRouter.calls, <String>['resume']);
    });

    testWidgets('в полёте поля заблокированы, кнопка в загрузке', (
      tester,
    ) async {
      final pending = Completer<Result<AppFailure, PreviousSession>>();
      when(() => harness.mocks.login(any())).thenAnswer((_) => pending.future);
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pump();

      expect(input(tester, 'E-mail').readOnly, isTrue);
      expect(input(tester, 'Пароль').readOnly, isTrue);
      expect(button(tester, submit).isLoading, isTrue);
      expect(tester.widget<TextLink>(find.byType(TextLink)).onTap, isNull);

      pending.complete(const Result.failure(InvalidCredentialsFailure()));
      await tester.pump();
    });

    testWidgets('S1.1-e: ошибка пароля, своя ссылка, одна кнопка', (
      tester,
    ) async {
      stubLogin(const Result.failure(InvalidCredentialsFailure()));
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pump();

      expect(find.text(wrongPassword), findsOneWidget);
      expect(find.text('Восстановить пароль'), findsOneWidget);
      expect(find.text('Забыли пароль?'), findsNothing);
      expect(find.text(createAccount), findsNothing);
      // Введённое не сбрасывается.
      expect(input(tester, 'Пароль').controller?.text, testPassword.value);
    });

    testWidgets('правка пароля выводит из S1.1-e', (tester) async {
      stubLogin(const Result.failure(InvalidCredentialsFailure()));
      await harness.pumpLogin(tester);
      await fill(tester);
      await tester.tap(find.text(submit));
      await tester.pump();

      await tester.enterText(field('Пароль'), 'Пароль2027');
      await tester.pump();

      expect(find.text(wrongPassword), findsNothing);
      expect(find.text(createAccount), findsOneWidget);
    });

    testWidgets('«Забыли пароль?» — восстановление с введённой почтой', (
      tester,
    ) async {
      await harness.pumpLogin(tester);
      await tester.enterText(field('E-mail'), 'm.ivanova@mail.ru');

      await tester.tap(find.text('Забыли пароль?'));

      expect(harness.loginRouter.resetEmails, <String>['m.ivanova@mail.ru']);
    });

    testWidgets('«Создать аккаунт» — регистрация', (tester) async {
      await harness.pumpLogin(tester);

      await tester.tap(find.text(createAccount));

      expect(harness.loginRouter.calls, <String>['register']);
    });

    testWidgets('почта не подтверждена — S1.3 с окном повтора', (tester) async {
      stubLogin(
        const Result.failure(
          EmailNotVerifiedFailure(resendAfter: Duration(seconds: 60)),
        ),
      );
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pump();

      expect(harness.loginRouter.verifyArgs, <VerifyEmailArgs>[
        VerifyEmailArgs(
          email: testEmail,
          resendAfter: const Duration(seconds: 60),
        ),
      ]);
      expect(find.text(wrongPassword), findsNothing);
    });

    testWidgets('письмо не ушло — диалог «Письмо не отправилось»', (
      tester,
    ) async {
      stubLogin(const Result.failure(MailUnavailableFailure()));
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pumpAndSettle();

      expect(find.text('Письмо не отправилось'), findsOneWidget);

      await tester.tap(find.text('Попробовать ещё раз'));
      await tester.pumpAndSettle();

      expect(harness.loginRouter.mailChoices, <MailFailedChoice>[
        MailFailedChoice.retry,
      ]);
      expect(find.byType(ConfirmDialog), findsNothing);
    });

    testWidgets('нет сети — тост, поля не сброшены', (tester) async {
      stubLogin(const Result.failure(NoConnectionFailure()));
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pump();

      expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
      expect(input(tester, 'E-mail').controller?.text, 'm.ivanova@mail.ru');
      await dismissToast(tester);
    });

    testWidgets('сервер не ответил — тост «Не удалось войти»', (tester) async {
      stubLogin(const Result.failure(NetworkInfraFailure(statusCode: 500)));
      await harness.pumpLogin(tester);
      await fill(tester);

      await tester.tap(find.text(submit));
      await tester.pump();

      expect(find.text('Не удалось войти. Попробуйте ещё раз'), findsOneWidget);
      expect(button(tester, submit).isEnabled, isTrue);
      await dismissToast(tester);
    });

    testWidgets('тач-зона «Забыли пароль?» — не меньше 48', (tester) async {
      await harness.pumpLogin(tester);

      expect(
        tester.getSize(find.byType(TextLink)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
      await harness.pumpLogin(
        tester,
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
